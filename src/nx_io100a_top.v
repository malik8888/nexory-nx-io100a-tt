`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// System Integration V0.3
// Date: 19 December 2026

module nx_io100a_top (

    input wire clk,
    input wire rst_n,

    input wire [3:0] digital_in,

    input wire spi_sclk,
    input wire spi_cs_n,
    input wire spi_mosi,

    output wire spi_miso,

    output wire [3:0] digital_out

);

    // Internal register bus

    wire [3:0] addr;

    wire [7:0] wr_data;
    wire [7:0] rd_data;

    wire wr_en;

    // Programmable controls

    wire rule_enable;
    wire rule_falling;

    wire record_enable;
    wire force_idle;

    wire [1:0] rule_input;
    wire [1:0] rule_output;
    wire [1:0] rule_action;

    wire [3:0] threshold;

    // Event core signals

    wire [3:0] sync_state;
    wire [3:0] filtered_state;

    wire [3:0] event_rise;
    wire [3:0] event_fall;

    wire [23:0] timestamp;

    wire tick_us;

    wire [31:0] head_data;

    wire [3:0] level;

    wire empty;
    wire full;
    wire overflow;

    wire pop;
    wire clear_overflow;

    // MODULE 008 - SPI interface

    nx_io_spi u_spi (

        .clk(clk),
        .rst_n(rst_n),

        .spi_sclk(spi_sclk),
        .spi_cs_n(spi_cs_n),

        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),

        .addr(addr),

        .wr_data(wr_data),
        .wr_en(wr_en),

        .rd_data(rd_data)

    );

    // MODULE 007 - Register bank

    nx_io_register_bank u_registers (

        .clk(clk),
        .rst_n(rst_n),

        .wr_en(wr_en),

        .addr(addr),

        .wr_data(wr_data),
        .rd_data(rd_data),

        .rule_enable(rule_enable),
        .rule_falling(rule_falling),

        .record_enable(record_enable),
        .force_idle(force_idle),

        .rule_input(rule_input),
        .rule_output(rule_output),
        .rule_action(rule_action),

        .threshold(threshold),

        .event_rise(event_rise),
        .event_fall(event_fall),

        .filtered_state(filtered_state),

        .outputs(digital_out),

        .head_data(head_data),

        .level(level),

        .empty(empty),
        .full(full),
        .overflow(overflow),

        .pop(pop),
        .clear_overflow(clear_overflow)

    );

    // MODULES 001 TO 006 - Event core

    nx_io_event_core u_event_core (

        .clk(clk),
        .rst_n(rst_n),

        .async_in(digital_in),

        .threshold(threshold),

        .rule_enable(rule_enable),
        .rule_falling(rule_falling),

        .rule_input(rule_input),
        .rule_output(rule_output),
        .rule_action(rule_action),

        .force_idle(force_idle),

        .record_enable(record_enable),

        .pop(pop),

        .clear_overflow(clear_overflow),

        .outputs(digital_out),

        .sync_state(sync_state),
        .filtered_state(filtered_state),

        .event_rise(event_rise),
        .event_fall(event_fall),

        .timestamp(timestamp),

        .tick_us(tick_us),

        .head_data(head_data),

        .level(level),

        .empty(empty),
        .full(full),
        .overflow(overflow)

    );

endmodule
