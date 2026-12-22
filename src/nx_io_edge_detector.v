`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Module 004: Digital Edge Detector
// Version: 0.1
// Date: 19 December 2026

module nx_io_edge_detector (

    input wire clk,
    input wire rst_n,

    input wire [3:0] filtered_in,

    output reg [3:0] event_rise,
    output reg [3:0] event_fall

);

    reg [3:0] previous_in;

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            previous_in <= 4'b0000;

            event_rise <= 4'b0000;

            event_fall <= 4'b0000;

        end

        else begin

            event_rise <= filtered_in & ~previous_in;

            event_fall <= ~filtered_in & previous_in;

            previous_in <= filtered_in;

        end

    end

endmodule
