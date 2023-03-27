`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_Motion_Command_Carrier;
    localparam integer sys_clk_period_ns = 10;
    localparam cross_axis_command_size_in_bytes = 10;
    localparam single_axis_command_size_in_bytes = 20;

    integer j;

    reg sys_clock;

    reg i_instruction_ready;
    reg [7:0] i_instruction_bits;


    wire o_cross_axis_command_ready;
    wire [8 * cross_axis_command_size_in_bytes - 1:0] o_cross_axis_command_bits;
    wire o_single_axis_command_ready;
    wire [8 * single_axis_command_size_in_bytes - 1:0] o_single_axis_command_bits;


    wire d_is_valid;
    wire [1:0] d_state;
    wire [4:0] d_buffered_count;
    wire d_single_axis_selected;
    wire d_cross_axis_selected;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: 0x%2x",
            $time, sys_clock, i_instruction_ready, i_instruction_bits);
        $display("\toutput: cross axis: %b, cross bits: 0x%020x, single: %b, single bits: 0x%040x",
            o_cross_axis_command_ready, o_cross_axis_command_bits, o_single_axis_command_ready, o_single_axis_command_bits);
        $display("\tdebug: valid: %1b, state: %2b, cnt: %d, single selected: %1b, cross selected: %1b",
            d_is_valid, d_state, d_buffered_count, d_single_axis_selected, d_cross_axis_selected);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            sys_clock = 1'b0;
            #5;
        end

        `TEST_CASE("should output correctly") begin
            @(negedge sys_clock);
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h81;
            displayAll();

            @(posedge sys_clock);
            displayAll();

            // command_no
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h00;

            @(posedge sys_clock);
            displayAll();
            // 忽略掉0x81这个字节

            // command_no
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();

            // time
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h03;

            // 中间插入一个无效数据测试
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b0;

            @(posedge sys_clock);
            displayAll();

            // time
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'hE8;

            @(posedge sys_clock);
            displayAll();

            // period
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h01;

            @(posedge sys_clock);
            displayAll();

            // period
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h02;

            @(posedge sys_clock);
            displayAll();

            // period
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h03;

            @(posedge sys_clock);
            displayAll();

            // period
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h04;

            @(posedge sys_clock);
            displayAll();

            // offset
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h05;

            @(posedge sys_clock);
            displayAll();

            // offset
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h06;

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
            `CHECK_EQUAL(o_cross_axis_command_ready, 1'b0);
            `CHECK_EQUAL(o_single_axis_command_ready, 1'b0);

            // motion type
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'h00;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_command_ready, 1'b1);
            `CHECK_EQUAL(o_single_axis_command_ready, 1'b0);
            `CHECK_EQUAL(o_cross_axis_command_bits, 80'h000103E8010203040506);

            // motion io
            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b1;
            i_instruction_bits = 8'hff;

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_command_ready, 1'b0);
            `CHECK_EQUAL(o_single_axis_command_ready, 1'b0);


            for (j = 0; j < 18; j = j + 1) begin
                @(negedge sys_clock);
                displayAll();
                i_instruction_ready = 1'b1;
                i_instruction_bits = j + 128;

                @(posedge sys_clock);
                displayAll();
                `CHECK_EQUAL(o_cross_axis_command_ready, 1'b0);
                `CHECK_EQUAL(o_single_axis_command_ready, 1'b0);
            end

            @(negedge sys_clock);
            displayAll();
            i_instruction_ready = 1'b0;

            @(posedge sys_clock);
            displayAll();
            // 本来应该在这个时钟出来的，因为加了Bits_Connector顺延到下个时钟
            `CHECK_EQUAL(o_cross_axis_command_ready, 1'b0);
            `CHECK_EQUAL(o_single_axis_command_ready, 1'b0);

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_command_ready, 1'b0);
            `CHECK_EQUAL(o_single_axis_command_ready, 1'b1);
            `CHECK_EQUAL(o_single_axis_command_bits, 160'h00ff808182838485868788898a8b8c8d8e8f9091);

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_cross_axis_command_ready, 1'b0);
            `CHECK_EQUAL(o_single_axis_command_ready, 1'b0);
        end
    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Motion_Command_Carrier test_instance (
        .i_sys_clock(sys_clock),
        .i_instruction_ready(i_instruction_ready),
        .i_instruction_bits(i_instruction_bits),
        .o_cross_axis_command_ready(o_cross_axis_command_ready),
        .o_cross_axis_command_bits(o_cross_axis_command_bits),
        .o_single_axis_command_ready(o_single_axis_command_ready),
        .o_single_axis_command_bits(o_single_axis_command_bits),
        .d_is_valid(d_is_valid),
        .d_state(d_state),
        .d_buffered_count(d_buffered_count),
        .d_single_axis_selected(d_single_axis_selected),
        .d_cross_axis_selected(d_cross_axis_selected)
    );

endmodule

