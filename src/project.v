/*
 * Nexory Advanced Systems Pvt. Ltd.
 * NX-IO100A Tiny Tapeout Integration
 * Target: IHP27a - SG13CMOS5L
 */

`timescale 1ns/1ps
`default_nettype none

module tt_um_malik8888_nx_io100a (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire [3:0] digital_out;
    wire spi_miso;

    nx_io100a_top u_core (
        .clk(clk),
        .rst_n(rst_n),
        .digital_in(ui_in[3:0]),
        .spi_mosi(ui_in[4]),
        .spi_sclk(ui_in[5]),
        .spi_cs_n(ui_in[6]),
        .spi_miso(spi_miso),
        .digital_out(digital_out)
    );

    assign uo_out = {
        3'b000,
        spi_miso,
        digital_out
    };

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused = &{ena, ui_in[7], uio_in, 1'b0};

endmodule

`default_nettype wire
