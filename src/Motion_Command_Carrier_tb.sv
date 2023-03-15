`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_Motion_Command_Carrier;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock;

    reg i_instruction_ready;
    reg [7:0] i_instruction_bits;


    wire o_cross_axis_selected;
    wire [23:0] o_cross_axis_command_bits;
    wire [2:0] o_selected_axis_no;
    wire [127:0] o_single_axis_command_bits;


    wire d_is_valid;
    wire [1:0] d_state;
    wire [4:0] d_buffered_count;
    wire [2:0] d_selected_axis_no;
    wire d_single_axis_data_ready;
    wire d_cross_axis_selected;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: 0x%2x, \n\to cross axis: %b, cross bits: 0x%6x, o axis no: %d, o axis bits: 0x%32x,\n\t\td is valid: %1b, d state: %2b, d cnt: %d, d axis no: %d, d axis ready: %1b, d cross ready: %1b",
            $time, sys_clock, i_instruction_ready, i_instruction_bits,
            o_cross_axis_selected, o_cross_axis_command_bits, o_selected_axis_no, o_single_axis_command_bits,
            d_is_valid, d_state, d_buffered_count, d_selected_axis_no, d_single_axis_data_ready, d_cross_axis_selected);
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

            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();

            // 中间插入一个无效数据测试
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b0;

            @(posedge sys_clock);
            displayAll();

            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'hE8;

            @(posedge sys_clock);
            displayAll();

            // 开始单轴
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h83;

            @(posedge sys_clock);
            displayAll();
            // 本来应该在这个时钟出来的，因为加了Bits_Connector顺延到下个时钟
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // axis number
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b1);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);
            `CHECK_EQUAL(o_cross_axis_command_bits, 24'h0103E8);

            // motion type
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'hff;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // 中间插入一个无效数据测试
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b0;
            i_instruction_bits = 8'h00;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h02;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h04;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h05;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h06;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h07;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h08;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h09;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h0A;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h0A;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h0B;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h0C;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h0D;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h0E;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // motion param
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h0F;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b000);

            // 插入一个无效数据测试
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h10;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_selected, 1'b0);
            `CHECK_EQUAL(o_selected_axis_no, 3'b011);
            `CHECK_EQUAL(o_single_axis_command_bits, 128'hff0102030405060708090a0a0b0c0d0e);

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
        .o_cross_axis_command_bits(o_cross_axis_command_bits),
        .o_selected_axis_no(o_selected_axis_no),
        .o_single_axis_command_bits(o_single_axis_command_bits),
        .d_is_valid(d_is_valid),
        .d_state(d_state),
        .d_buffered_count(d_buffered_count),
        .d_selected_axis_no(d_selected_axis_no),
        .d_single_axis_data_ready(d_single_axis_data_ready),
        .d_cross_axis_selected(d_cross_axis_selected)
    );

endmodule

