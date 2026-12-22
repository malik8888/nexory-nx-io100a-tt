`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Module 003: Programmable Input Filter
// Version: 0.1
// Date: 19 December 2026

module nx_io_input_filter (

    input wire clk,
    input wire rst_n,

    input wire [3:0] sync_in,
    input wire [3:0] threshold,

    output reg [3:0] filtered_out

);

    reg [3:0] count [0:3];

    integer i;

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            filtered_out <= 4'b0000;

            for (i = 0; i < 4; i = i + 1)
                count[i] <= 4'b0000;

        end

        else begin

            for (i = 0; i < 4; i = i + 1) begin

                // Input agrees with current output

                if (sync_in[i] == filtered_out[i]) begin

                    count[i] <= 4'b0000;

                end

                // Required stable samples reached

                else if (
                    (threshold <= 4'd1) ||
                    (count[i] >= (threshold - 4'd1))
                ) begin

                    filtered_out[i] <= sync_in[i];

                    count[i] <= 4'b0000;

                end

                // Continue qualifying the new state

                else begin

                    count[i] <= count[i] + 4'd1;

                end

            end

        end

    end

endmodule
