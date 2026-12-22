`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Module 006: Intelligent Event Recorder
// Version: 0.1
// Date: 19 December 2026

module nx_io_event_fifo (

    input wire clk,
    input wire rst_n,

    input wire record_enable,

    input wire [3:0] event_rise,
    input wire [3:0] event_fall,

    input wire [23:0] timestamp,

    input wire pop,
    input wire clear_overflow,

    output wire [31:0] head_data,

    output reg [2:0] level,

    output wire empty,
    output wire full,

    output reg overflow

);

    reg [31:0] memory [0:3];

    reg [1:0] write_ptr;
    reg [1:0] read_ptr;

    wire push_request;
    wire do_push;
    wire do_pop;

    assign empty = (level == 3'd0);

    assign full = (level == 3'd4);

    assign push_request =
        record_enable &&
        (|(event_rise | event_fall));

    assign do_pop = pop && !empty;

    assign do_push =
        push_request && (!full || do_pop);

    assign head_data =
        empty ? 32'd0 : memory[read_ptr];

    // Event memory
    // Contents are inaccessible when FIFO is empty.

    always @(posedge clk) begin

        if (rst_n && do_push)

            memory[write_ptr] <= {
                timestamp,
                event_fall,
                event_rise
            };

    end

    // FIFO control

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            write_ptr <= 2'd0;
            read_ptr <= 2'd0;

            level <= 3'd0;

            overflow <= 1'b0;

        end

        else begin

            if (do_push)
                write_ptr <= write_ptr + 2'd1;

            if (do_pop)
                read_ptr <= read_ptr + 2'd1;

            case ({do_push, do_pop})

                2'b10:
                    level <= level + 3'd1;

                2'b01:
                    level <= level - 3'd1;

                default:
                    level <= level;

            endcase

            if (clear_overflow)
                overflow <= 1'b0;

            // New overflow has priority over clearing.

            if (push_request && !do_push)
                overflow <= 1'b1;

        end

    end

endmodule
