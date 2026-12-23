## How it works

NX-IO100A is a four-channel digital I/O event controller. It synchronizes four digital inputs, qualifies their stability using a programmable filter, detects transitions, executes one configurable rule (clear, set or toggle an output) and stores up to eight timestamped event records. An SPI slave configures and reads the registers. The system clock is 10 MHz, giving a nominal timestamp tick of 1 microsecond (24-bit wrap around). Reset is active low; outputs start forced idle.

## How to test

Supply the system clock at 10 MHz and assert rst_n low, then release reset with SPI chip select high. SPI uses mode 0, MSB first, with 16-bit transactions. Start testing at 500 kHz SPI with adequately spaced CS and data edges; the maximum SPI rate is not yet characterized. First byte is 0x00–0x0F for a read or 0x80–0x8F for a write; second byte carries write data or clocks out read data. The MISO pin is dedicated and drives zero when CS is inactive.

| Address | Function |
| --- | --- |
| 0x0 | Chip ID (0xA1) |
| 0x1 | Register interface version (0x03) |
| 0x2 | Control: bit 0 rule enable, bit 1 falling edge, bit 2 recording enable, bit 3 force idle |
| 0x3 | Rule: bits 1:0 input, 3:2 output, 5:4 action (0 clear, 1 set, 2 toggle, 3 no-op) |
| 0x4 | Filter threshold, low four bits (0/1 accepts one synchronized sample) |
| 0x5 | FIFO status: bits 3:0 level, bit 4 empty, bit 5 full, bit 6 overflow |
| 0x6 | Output state in upper nibble, filtered input state in lower nibble |
| 0x7 | Write bit 0 to pop, bit 1 to clear overflow |
| 0x8–0xB | FIFO head record, little endian: rise mask bits 3:0, fall mask 7:4, timestamp 31:8 |
| 0xC | Sticky edge flags: bits 3:0 rising, bits 7:4 falling. Write 1 to clear individual flags; new events take priority. |
| 0xD | Write bit 0 to capture input/output states. Read upper nibble for captured outputs and lower nibble for captured inputs. |
| 0xE-0xF | Reserved |

Read 0x0 and expect 0xA1. Set rule register 0x3 to 0x20, threshold 0x4 to 4 and control 0x2 to 5. A sufficiently long rising edge on DIN0 toggles DOUT0 and records the event. Read the FIFO status and head record before issuing a pop. Assert reset to restore defaults. See the repository's pin-level Cocotb regression for further examples.

## External hardware

Use a compatible Tiny Tapeout board/controller or test fixture, a 10 MHz clock source, and a host capable of SPI mode 0 and driving digital inputs. Follow the shuttle's board voltage and pin specifications. No external analog peripheral is required.


## Event recording and state capture

The FIFO stores one 32-bit record per qualifying event
cycle. Simultaneous channel transitions are represented
by rising and falling edge masks within the same record.

The FIFO holds eight records. New records are rejected
when full unless a simultaneous pop frees an entry.
A rejected record sets the overflow flag.

Before reading a FIFO record, check that the FIFO is
not empty. Read all four record bytes before popping.
Do not allow another host operation to pop or reset
the FIFO during a multi-byte read.

Sticky edge flags operate independently of FIFO recording.
Reading these flags does not clear them. Write a one
to each bit that should be cleared. A simultaneous
new event takes priority over clearing.

Sticky flags indicate whether a transition occurred;
they do not count repeated transitions.

Write 0x01 to register 0x0D to capture the current
filtered inputs and output states. The captured value
remains unchanged until another capture or reset.

## Operating limits

- Target system clock: 10 MHz.
- Initial SPI test frequency: 500 kHz, mode 0.
- Maximum SPI and system clock frequencies are not
  yet characterized on manufactured silicon.
- Shared input filter threshold: 0 to 15 samples.
- One configurable hardware event rule.
- Timestamp wraps every 16.777216 seconds at a
  10 MHz system clock.
- No dedicated interrupt output in this revision.
- No direct industrial field-voltage interface.
- Use appropriate external signal conditioning,
  protection and output-driver circuitry.

## Verification status

The V02.2 development design passed RTL regression,
Verilog boundary tests, GDS generation, gate-level
simulation, and Tiny Tapeout precheck.

Physical silicon characterization remains pending.
This design is a pre-silicon engineering prototype,
not a qualified industrial control device.
