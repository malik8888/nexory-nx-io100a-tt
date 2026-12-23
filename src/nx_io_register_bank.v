`timescale 1ns/1ps

// NEXORY ADVANCED SYSTEMS PRIVATE LIMITED
// Semiconductor R&D Division
// Project: NX-IO100A
// Module 007: Programmable Register Bank
// Version: 0.1
// Date: 19 December 2026

module nx_io_register_bank (

    input wire clk,
    input wire rst_n,

    input wire wr_en,

    input wire [3:0] addr,

    input wire [7:0] wr_data,

    output reg [7:0] rd_data,

    output wire rule_enable,
    output wire rule_falling,

    output wire record_enable,
    output wire force_idle,

    output wire [1:0] rule_input,
    output wire [1:0] rule_output,
    output wire [1:0] rule_action,

    output reg [3:0] threshold,

    input wire [3:0] event_rise,
    input wire [3:0] event_fall,

    input wire [3:0] filtered_state,
    input wire [3:0] outputs,

    input wire [31:0] head_data,

    input wire [3:0] level,

    input wire empty,
    input wire full,
    input wire overflow,

    output reg pop,
    output reg clear_overflow

);

    reg [3:0] control_reg;

    reg [5:0] rule_reg;

    reg [7:0] edge_flags;
    reg [7:0] state_snapshot;

    wire [7:0] new_edges;
    wire [7:0] edge_clear_mask;

    assign new_edges = {event_fall, event_rise};

    assign edge_clear_mask =
        (wr_en && addr == 4'hC) ? wr_data : 8'd0;

    assign rule_enable = control_reg[0];

    assign rule_falling = control_reg[1];

    assign record_enable = control_reg[2];

    assign force_idle = control_reg[3];

    assign rule_input = rule_reg[1:0];

    assign rule_output = rule_reg[3:2];

    assign rule_action = rule_reg[5:4];

    // Register writes

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            // Start with outputs forced idle.
            // Rules and recording disabled.

            control_reg <= 4'b1000;

            rule_reg <= 6'd0;

            threshold <= 4'd1;

            edge_flags <= 8'd0;
            state_snapshot <= 8'd0;

            pop <= 1'b0;

            clear_overflow <= 1'b0;

        end

        else begin

            // New events take priority over software clearing.
            edge_flags <=
                (edge_flags & ~edge_clear_mask) | new_edges;

            // Commands are one-cycle pulses.

            pop <= 1'b0;

            clear_overflow <= 1'b0;

            if (wr_en) begin

                case (addr)

                    4'h2:
                        control_reg <= wr_data[3:0];

                    4'h3:
                        rule_reg <= wr_data[5:0];

                    4'h4:
                        threshold <= wr_data[3:0];

                    4'h7: begin

                        pop <= wr_data[0];

                        clear_overflow <= wr_data[1];

                    end

                    4'hD: begin
                        if (wr_data[0])
                            state_snapshot <=
                                {outputs, filtered_state};
                    end

                    default: begin
                    end

                endcase

            end

        end

    end

    // Register reads

    always @* begin

        case (addr)

            4'h0:
                rd_data = 8'hA1;

            4'h1:
                rd_data = 8'h03;

            4'h2:
                rd_data = {4'd0, control_reg};

            4'h3:
                rd_data = {2'd0, rule_reg};

            4'h4:
                rd_data = {4'd0, threshold};

            4'h5:
                rd_data = {
                    1'b0,
                    overflow,
                    full,
                    empty,
                    level
                };

            4'h6:
                rd_data = {
                    outputs,
                    filtered_state
                };

            4'h7:
                rd_data = 8'd0;

            4'h8:
                rd_data = head_data[7:0];

            4'h9:
                rd_data = head_data[15:8];

            4'hA:
                rd_data = head_data[23:16];

            4'hB:
                rd_data = head_data[31:24];

            4'hC:
                rd_data = edge_flags;

            4'hD:
                rd_data = state_snapshot;

            default:
                rd_data = 8'd0;

        endcase

    end

endmodule
