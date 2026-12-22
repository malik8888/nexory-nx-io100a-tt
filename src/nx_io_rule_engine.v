`timescale 1ns/1ps

module nx_io_rule_engine (

    input  wire       clk,
    input  wire       rst_n,

    input  wire [3:0] event_rise,
    input  wire [3:0] event_fall,

    input  wire       rule_enable,
    input  wire       rule_falling,
    input  wire [1:0] rule_input,
    input  wire [1:0] rule_output,
    input  wire [1:0] rule_action,

    input  wire       force_idle,

    output reg  [3:0] outputs

);

    wire selected_event;

    assign selected_event = rule_falling
        ? event_fall[rule_input]
        : event_rise[rule_input];

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            outputs <= 4'b0000;
        end
        else if (force_idle) begin
            outputs <= 4'b0000;
        end
        else if (rule_enable && selected_event) begin

            case (rule_action)

                2'b00:
                    outputs[rule_output] <= 1'b0;

                2'b01:
                    outputs[rule_output] <= 1'b1;

                2'b10:
                    outputs[rule_output] <=
                        ~outputs[rule_output];

                default:
                    outputs <= outputs;

            endcase

        end

    end

endmodule
