`timescale 1ns/1ps

module register_bank_unit_tb;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n = 0;

    reg wr_en = 0;
    reg [3:0] addr = 0;
    reg [7:0] wr_data = 0;

    reg [3:0] event_rise = 0;
    reg [3:0] event_fall = 0;

    reg [3:0] filtered_state = 0;
    reg [3:0] outputs = 0;

    wire [7:0] rd_data;

    nx_io_register_bank dut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .addr(addr),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .event_rise(event_rise),
        .event_fall(event_fall),
        .filtered_state(filtered_state),
        .outputs(outputs),
        .head_data(32'd0),
        .level(4'd0),
        .empty(1'b1),
        .full(1'b0),
        .overflow(1'b0)
    );

    task step;
        input [3:0] address;
        input [7:0] data;
        input write_enable;
        input [3:0] rise;
        input [3:0] fall;
        begin
            @(negedge clk);
            addr = address;
            wr_data = data;
            wr_en = write_enable;
            event_rise = rise;
            event_fall = fall;

            @(posedge clk);
            #1;
        end
    endtask

    task check_data;
        input [7:0] expected;
        begin
            if (rd_data !== expected)
                $fatal(
                    1,
                    "Register %h: got %h expected %h",
                    addr, rd_data, expected
                );
        end
    endtask

    initial begin

        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        // Reset defaults.
        step(4'hC, 0, 0, 0, 0);
        check_data(8'h00);

        // Capture rising and falling events.
        step(4'hC, 0, 0, 4'h3, 4'h4);
        check_data(8'h43);

        // Clear a flag while that same event arrives.
        step(4'hC, 8'h01, 1, 4'h1, 0);
        check_data(8'h43);

        $display("PASS: New rising event survives clear");

        // Clear falling flag while same event arrives.
        step(4'hC, 8'h40, 1, 0, 4'h4);
        check_data(8'h43);

        $display("PASS: New falling event survives clear");

        // Clear old flags and preserve different new events.
        step(4'hC, 8'hFF, 1, 4'h8, 4'h2);
        check_data(8'h28);

        $display("PASS: Clear-all preserves new events");

        // Clear selected flags.
        step(4'hC, 8'h08, 1, 0, 0);
        check_data(8'h20);

        step(4'hC, 8'h00, 1, 0, 0);
        check_data(8'h20);

        // Reading must not clear the flags.
        step(4'hC, 8'hFF, 0, 0, 0);
        check_data(8'h20);

        $display("PASS: Selective clear and nondestructive read");

        // Capture nonzero output and input states.
        filtered_state = 4'hA;
        outputs = 4'h5;

        step(4'hD, 8'h01, 1, 0, 0);
        check_data(8'h5A);

        filtered_state = 4'h3;
        outputs = 4'hC;

        step(4'hD, 8'h00, 1, 0, 0);
        check_data(8'h5A);

        step(4'hD, 8'h02, 1, 0, 0);
        check_data(8'h5A);

        step(4'hD, 8'h01, 1, 0, 0);
        check_data(8'hC3);

        $display("PASS: Input/output snapshot retention");

        // Reset clears the new registers.
        @(negedge clk);
        rst_n = 0;
        wr_en = 0;
        #1;

        addr = 4'hC;
        #1;
        check_data(8'h00);

        addr = 4'hD;
        #1;
        check_data(8'h00);

        $display("PASS: Reset clears stored states");

        $display(
            "===== ALL STATE CAPTURE BOUNDARY TESTS PASSED ====="
        );

        $finish;
    end

endmodule
