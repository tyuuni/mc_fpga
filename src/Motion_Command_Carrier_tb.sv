`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_Motion_Command_Carrier;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock;

    reg i_instruction_ready;
    reg [7:0] i_instruction_bits;


    wire o_cross_axis_selected;
    wire [2:0] o_selected_axis_no;
    wire [7:0] o_instruction_bits;

    wire d_is_valid;
    wire [1:0] d_state;
    wire [4:0] d_buffered_count;
    wire [2:0] d_selected_axis_no;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: 0x%2x, \n\to cross axis: %b, o axis no: %d, o bits: 0x%2x, \n\td is valid: %1b, d state: %2b, d cnt: %d, d axis no: %d",
            $time, sys_clock, i_instruction_ready, i_instruction_bits, o_cross_axis_selected, o_selected_axis_no, o_instruction_bits, d_is_valid,
            d_state, d_buffered_count, d_selected_axis_no);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            sys_clock = 1'b0;
        end

        `TEST_CASE("should output correctly") begin
            @(negedge sys_clock);
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h81;
            displayAll();

            @(posedge sys_clock);
            displayAll();

            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();
            // 忽略掉0x81这个字节
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b1);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);
            `CHECK_EQUAL(o_instruction_bits, 8'h01);

            // 中间插入一个无效数据测试
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b0;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b1);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);
            `CHECK_EQUAL(o_instruction_bits, 8'h03);

            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'hE8;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // 开始单轴
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h83;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b1);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);
            `CHECK_EQUAL(o_instruction_bits, 8'hE8);

            // axis number
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion type
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion type
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b011);

            // 中间插入一个无效数据测试
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b0;
            i_instruction_bits = 8'h00;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b011);
            `CHECK_EQUAL(o_instruction_bits, 8'h01);

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

        end
    end

    Motion_Command_Carrier test_instance (
        .i_sys_clock(sys_clock),
        .i_instruction_ready(i_instruction_ready),
        .i_instruction_bits(i_instruction_bits),
        .o_cross_axis_selected(o_cross_axis_selected),
        .o_selected_axis_no(o_selected_axis_no),
        .o_instruction_bits(o_instruction_bits),
        .d_is_valid(d_is_valid),
        .d_state(d_state),
        .d_buffered_count(d_buffered_count),
        .d_selected_axis_no(d_selected_axis_no)
    );

endmodule

