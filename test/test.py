# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0
# NX-IO100A external-pin regression, also intended for official gate-level simulation.

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import Timer

SYS_NS = 100
HALF_SPI_NS = 1000  # Conservative 500 kHz SPI; not a characterized maximum.


class Host:
    def __init__(self, dut):
        self.dut = dut
        self.pins = 0x40

    def drive(self, mask, value):
        self.pins = (self.pins & ~mask) | (value & mask)
        self.dut.ui_in.value = self.pins

    async def wait(self, cycles=12):
        await Timer(cycles * SYS_NS, unit="ns")

    def outputs(self):
        assert int(self.dut.uio_oe.value) == 0
        assert int(self.dut.uio_out.value) == 0
        output = int(self.dut.uo_out.value)
        assert output & 0xE0 == 0
        if self.pins & 0x40:
            assert output & 0x10 == 0
        return output & 15

    async def reset(self):
        self.dut.ena.value = 1
        self.dut.uio_in.value = 0
        self.dut.rst_n.value = 0
        self.drive(0xFF, 0x40)
        await self.wait(12)
        self.dut.rst_n.value = 1
        await self.wait(12)
        assert self.outputs() == 0

    async def transfer(self, header, data=0, nbits=16):
        self.drive(0x70, 0)
        await Timer(HALF_SPI_NS, unit="ns")
        word = (header << 8) | data
        received = 0
        for i in range(nbits):
            self.drive(0x10, ((word >> (15 - i)) & 1) << 4 if i < 16 else 0)
            await Timer(HALF_SPI_NS, unit="ns")
            self.drive(0x20, 0x20)
            await Timer(HALF_SPI_NS, unit="ns")
            received = (received << 1) | ((int(self.dut.uo_out.value) >> 4) & 1)
            self.drive(0x20, 0)
        await Timer(HALF_SPI_NS, unit="ns")
        self.drive(0x70, 0x40)
        await self.wait(12)
        self.outputs()
        return received & 0xFF

    async def read(self, addr):
        return await self.transfer(addr)

    async def write(self, addr, value):
        await self.transfer(0x80 | addr, value)

    async def expect(self, addr, value):
        got = await self.read(addr)
        assert got == value, f"register {addr:02X}: got {got:02X}, expected {value:02X}"

    async def event(self, value):
        self.drive(0x0F, value)
        await self.wait(25)

    async def record(self):
        word = 0
        for i in range(4):
            word |= (await self.read(8 + i)) << (8 * i)
        return (word >> 8, (word >> 4) & 15, word & 15)


@cocotb.test()
async def nx_io100a_wrapper_regression(dut):
    cocotb.start_soon(Clock(dut.clk, SYS_NS, unit="ns").start())
    host = Host(dut)
    await host.reset()
    # Reset defaults, identity, unused address and empty data.
    for addr, value in [(0, 0xA1), (1, 3), (2, 8), (3, 0), (4, 1),
                        (5, 0x10), (6, 0), (7, 0), (8, 0), (9, 0),
                        (10, 0), (11, 0), (12, 0), (15, 0)]:
        await host.expect(addr, value)
    host.drive(0x80, 0x80)
    dut.uio_in.value = 0xFF
    await host.wait()
    await host.expect(0, 0xA1)
    host.drive(0x80, 0)
    dut.uio_in.value = 0

    # Configure rising DIN0 -> toggle DOUT0, recording enabled.
    await host.write(3, 0x20)
    await host.write(4, 4)
    await host.write(2, 5)
    for addr, value in [(2, 5), (3, 0x20), (4, 4)]:
        await host.expect(addr, value)
    # One-clock glitch must not qualify four stable samples.
    host.drive(1, 1)
    await host.wait(1)
    host.drive(1, 0)
    await host.wait(25)
    await host.expect(6, 0)
    await host.expect(5, 0x10)

    # Eight events fill FIFO; rule operates independently even when full.
    for value, output, level in [(1, 1, 1), (0, 1, 2), (2, 1, 3), (0, 1, 4), (4, 1, 5), (0, 1, 6), (8, 1, 7), (0, 1, 8)]:
        await host.event(value)
        assert host.outputs() == output
        await host.expect(6, (output << 4) | value)
        await host.expect(5, level | (0x20 if level == 8 else 0))
    await host.event(1)
    assert host.outputs() == 0
    await host.expect(5, 0x68)
    # Stop recording before peeking the eight stable records.
    await host.write(2, 1)
    last_stamp = None
    for i, (fall, rise) in enumerate([(0, 1), (1, 0), (0, 2), (2, 0), (0, 4), (4, 0), (0, 8), (8, 0)]):
        stamp, got_fall, got_rise = await host.record()
        assert (got_fall, got_rise) == (fall, rise)
        if last_stamp is not None:
            assert stamp > last_stamp, "timestamps must increase in this short test"
        last_stamp = stamp
        await host.write(7, 1)
        remaining = 7 - i
        await host.expect(5, 0x40 | remaining | (0x10 if remaining == 0 else 0))
    await host.write(7, 3)  # empty pop has no effect; clear overflow
    await host.expect(5, 0x10)
    assert await host.record() == (0, 0, 0)

    # Invalid, partial and excess-length writes must not alter control.
    await host.transfer(0x82, 0x08, 12)
    await host.expect(2, 1)
    await host.transfer(0x92, 0x08)
    await host.expect(2, 1)
    await host.transfer(0x82, 0x08, 17)
    await host.expect(2, 1)
    await host.write(0, 0)
    await host.expect(0, 0xA1)

    # Recording disabled: rule still operates; force-idle clears outputs.
    await host.event(0)
    await host.event(1)
    assert host.outputs() == 1
    await host.expect(5, 0x10)
    await host.write(2, 8)
    assert host.outputs() == 0
    # Falling-edge rule, DIN2 -> set DOUT3.
    await host.write(3, 0x1E)
    await host.write(2, 3)
    await host.event(4)
    assert host.outputs() == 0
    await host.event(0)
    assert host.outputs() == 8
    await host.expect(5, 0x10)
    # Recording enabled while rule disabled; forced idle remains asserted.
    await host.write(2, 0x0C)
    await host.event(8)
    assert host.outputs() == 0
    await host.expect(5, 1)
    _, fall, rise = await host.record()
    assert (fall, rise) == (0, 8)
    await host.reset()
    await host.expect(0, 0xA1)
    await host.expect(2, 8)
    await host.expect(5, 0x10)
    await host.expect(6, 0)
    dut._log.info("NX-IO100A external-pin regression completed")


@cocotb.test()
async def nx_io100a_fifo_wraparound(dut):
    cocotb.start_soon(Clock(dut.clk, SYS_NS, unit="ns").start())
    host = Host(dut)
    await host.reset()

    # Enable recording, keep physical outputs idle.
    await host.write(2, 0x0C)

    # Insert six records.
    for i in range(6):
        await host.event(1 if i % 2 == 0 else 0)
        await host.expect(5, i + 1)

    # Consume three records.
    for i in range(3):
        _, fall, rise = await host.record()
        assert (fall, rise) == (
            (0, 1) if i % 2 == 0 else (1, 0)
        )
        await host.write(7, 1)
        await host.expect(5, 5 - i)

    # Insert five more, forcing the write pointer to wrap.
    for i in range(6, 11):
        await host.event(1 if i % 2 == 0 else 0)
        level = i - 2
        await host.expect(
            5, level | (0x20 if level == 8 else 0)
        )

    await host.expect(5, 0x28)

    # Disable recording and verify all eight remaining entries.
    await host.write(2, 8)
    last_stamp = None

    for i in range(3, 11):
        stamp, fall, rise = await host.record()

        assert (fall, rise) == (
            (0, 1) if i % 2 == 0 else (1, 0)
        )

        if last_stamp is not None:
            assert stamp > last_stamp

        last_stamp = stamp
        await host.write(7, 1)

    await host.expect(5, 0x10)
    assert await host.record() == (0, 0, 0)

    dut._log.info("8-entry FIFO wraparound verified")


@cocotb.test()
async def nx_io100a_state_capture(dut):
    cocotb.start_soon(
        Clock(dut.clk, SYS_NS, unit="ns").start()
    )

    host = Host(dut)
    await host.reset()

    await host.expect(1, 3)
    await host.expect(0xC, 0)
    await host.expect(0xD, 0)

    # Recording and rules remain disabled.
    # Edge flags must operate independently.

    await host.event(1)
    await host.expect(0xC, 0x01)

    await host.event(0)
    await host.expect(0xC, 0x11)

    await host.event(6)
    await host.expect(0xC, 0x17)

    # Capture current input and output states.
    await host.write(0xD, 1)
    await host.expect(0xD, 0x06)

    # Inputs change, but snapshot must remain stable.
    await host.event(8)
    await host.expect(6, 8)
    await host.expect(0xD, 0x06)
    await host.expect(0xC, 0x7F)

    # Selectively clear flags.
    await host.write(0xC, 0x25)
    await host.expect(0xC, 0x5A)

    # Clear all flags.
    await host.write(0xC, 0xFF)
    await host.expect(0xC, 0)

    # Writing zero must not capture a new snapshot.
    await host.write(0xD, 0)
    await host.expect(0xD, 0x06)

    # Explicitly capture new state.
    await host.write(0xD, 1)
    await host.expect(0xD, 0x08)

    # Edge monitoring must not fill disabled FIFO.
    await host.expect(5, 0x10)

    # Reset clears all stored states.
    await host.reset()
    await host.expect(0xC, 0)
    await host.expect(0xD, 0)

    dut._log.info(
        "V02.2 edge flags and state capture verified"
    )
