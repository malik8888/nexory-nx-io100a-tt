`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Module 002: Digital Input Synchronizer
// Version: 0.1

module nx_io_input_sync (

    input wire clk,
    input wire rst_n,

    input wire [3:0] async_in,

    output wire [3:0] sync_in

);

    (* async_reg = "true" *)
    reg [3:0] sync_stage1;

    (* async_reg = "true" *)
    reg [3:0] sync_stage2;

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            sync_stage1 <= 4'b0000;
            sync_stage2 <= 4'b0000;

        end

        else begin

            sync_stage1 <= async_in;
            sync_stage2 <= sync_stage1;

        end

    end

    assign sync_in = sync_stage2;

endmodule
