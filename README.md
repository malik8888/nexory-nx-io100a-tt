# Nexory NX-IO100A

## Intelligent Digital I/O Controller ASIC

Developed by Nexory Advanced Systems Pvt. Ltd.

NX-IO100A is an open-source digital ASIC prototype
for intelligent input processing, event detection,
output control and timestamped event recording.

## Technical Specifications

- Technology: IHP SG13CMOS5L
- Fabrication platform: Tiny Tapeout IHP27a
- Tile allocation: 1x2
- Target clock: 10 MHz
- Four digital inputs
- Four digital outputs
- SPI register interface
- Programmable input filtering
- Configurable event rule engine
- Eight-entry, 32-bit timestamped event FIFO
- 24-bit timestamp counter with nominal 1 us resolution
- Persistent rising and falling edge flags
- Software-triggered input/output state snapshot
- Register interface version: 0x03

## Documentation

See [Chip Documentation](docs/info.md).

## Development Status

Pre-silicon prototype targeting Tiny Tapeout IHP27a.
Fabricated silicon validation is pending.

## License

Apache License 2.0.
Built using the official Tiny Tapeout Verilog template.
