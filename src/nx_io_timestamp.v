`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Module 005: Precision Timestamp Counter
// Version: 0.1
// Date: 19 December 2026

module nx_io_timestamp #(

    parameter integer WIDTH = 24

)(

    input wire clk,
    input wire rst_n,

    output reg [WIDTH-1:0] timestamp,

    output reg tick_us

);

    reg [3:0] divider;

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            divider <= 4'd0;

            timestamp <= {WIDTH{1'b0}};

            tick_us <= 1'b0;

        end

        else begin

            tick_us <= 1'b0;

            if (divider == 4'd9) begin

                divider <= 4'd0;

                timestamp <= timestamp + 1'b1;

                tick_us <= 1'b1;

            end

            else begin

                divider <= divider + 4'd1;

            end

        end

    end

endmodule
