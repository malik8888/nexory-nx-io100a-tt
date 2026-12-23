`timescale 1ns/1ps

module fifo_unit_tb;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n = 0;
    reg record_enable = 1;
    reg [3:0] event_rise = 0;
    reg [3:0] event_fall = 0;
    reg [23:0] timestamp = 0;
    reg pop = 0;
    reg clear_overflow = 0;

    wire [31:0] head_data;
    wire [3:0] level;
    wire empty, full, overflow;

    integer i;

    nx_io_event_fifo dut (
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

    task step;
        input push_req;
        input pop_req;
        input clear_req;
        input [23:0] stamp;
        begin
            @(negedge clk);
            event_rise = push_req ? 4'b0001 : 4'b0000;
            pop = pop_req;
            clear_overflow = clear_req;
            timestamp = stamp;
            @(posedge clk);
            #1;
        end
    endtask

    task check_status;
        input [3:0] expected_level;
        input expected_overflow;
        begin
            if (level !== expected_level ||
                empty !== (expected_level == 0) ||
                full !== (expected_level == 8) ||
                overflow !== expected_overflow)
                $fatal(1, "FIFO status mismatch");
        end
    endtask

    task check_head;
        input [23:0] stamp;
        begin
            if (head_data !== {stamp, 4'b0000, 4'b0001})
                $fatal(1, "FIFO record ordering mismatch");
        end
    endtask

    initial begin
        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        check_status(0, 0);

        step(0, 1, 0, 0);
        check_status(0, 0);
        $display("PASS: Empty pop protection");

        for (i = 1; i <= 8; i = i + 1) begin
            step(1, 0, 0, i);
            check_status(i, 0);
        end

        check_head(1);
        $display("PASS: Eight-entry capacity");

        step(1, 0, 0, 9);
        check_status(8, 1);
        check_head(1);
        $display("PASS: Overflow protection");

        step(0, 0, 1, 0);
        check_status(8, 0);

        step(1, 1, 0, 9);
        check_status(8, 0);
        check_head(2);
        $display("PASS: Simultaneous push/pop at full capacity");

        for (i = 2; i <= 9; i = i + 1) begin
            check_head(i);
            step(0, 1, 0, 0);
            check_status(9-i, 0);
        end

        $display("PASS: Record ordering after pointer wrap");

        step(1, 1, 0, 10);
        check_status(1, 0);
        check_head(10);
        $display("PASS: Simultaneous push/pop when empty");

        @(negedge clk);
        rst_n = 0;
        #1;

        check_status(0, 0);

        if (head_data !== 32'd0)
            $fatal(1, "Reset failed");

        $display("PASS: Reset recovery");
        $display("===== ALL FIFO BOUNDARY TESTS PASSED =====");

        $finish;
    end

endmodule
