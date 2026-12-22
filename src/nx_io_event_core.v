`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Integrated Event Processing Core V0.2
// Date: 19 December 2026

module nx_io_event_core (

    input wire clk,
    input wire rst_n,

    input wire [3:0] async_in,

    input wire [3:0] threshold,

    input wire rule_enable,
    input wire rule_falling,

    input wire [1:0] rule_input,
    input wire [1:0] rule_output,
    input wire [1:0] rule_action,

    input wire force_idle,

    input wire record_enable,
    input wire pop,
    input wire clear_overflow,

    output wire [3:0] outputs,

    output wire [3:0] sync_state,
    output wire [3:0] filtered_state,

    output wire [3:0] event_rise,
    output wire [3:0] event_fall,

    output wire [23:0] timestamp,

    output wire tick_us,

    output wire [31:0] head_data,

    output wire [2:0] level,

    output wire empty,
    output wire full,
    output wire overflow

);

    // Previously verified four-module core

    // MODULE 002 - INPUT SYNCHRONIZER

    nx_io_input_sync u_sync (

        .clk(clk),
        .rst_n(rst_n),

        .async_in(async_in),

        .sync_in(sync_state)

    );

    // MODULE 003 - INPUT FILTER

    nx_io_input_filter u_filter (

        .clk(clk),
        .rst_n(rst_n),

        .sync_in(sync_state),

        .threshold(threshold),

        .filtered_out(filtered_state)

    );

    // MODULE 004 - EDGE DETECTOR

    nx_io_edge_detector u_edge (

        .clk(clk),
        .rst_n(rst_n),

        .filtered_in(filtered_state),

        .event_rise(event_rise),
        .event_fall(event_fall)

    );

    // MODULE 001 - RULE ENGINE

    nx_io_rule_engine u_rule (

        .clk(clk),
        .rst_n(rst_n),

        .event_rise(event_rise),
        .event_fall(event_fall),

        .rule_enable(rule_enable),
        .rule_falling(rule_falling),

        .rule_input(rule_input),
        .rule_output(rule_output),
        .rule_action(rule_action),

        .force_idle(force_idle),

        .outputs(outputs)

    );

    // Precision timestamp counter

    nx_io_timestamp u_timestamp (

        .clk(clk),
        .rst_n(rst_n),

        .timestamp(timestamp),

        .tick_us(tick_us)

    );

    // Intelligent event recorder

    nx_io_event_fifo u_fifo (

        .clk(clk),
        .rst_n(rst_n),

        .record_enable(record_enable),

        .event_rise(event_rise),
        .event_fall(event_fall),

        .timestamp(timestamp),

        .pop(pop),

        .clear_overflow(clear_overflow),

        .head_data(head_data),

        .level(level),

        .empty(empty),
        .full(full),
        .overflow(overflow)

    );

endmodule

