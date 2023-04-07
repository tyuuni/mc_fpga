`include "vunit_defines.svh"

`timescale 1ns / 1ps
// TODO: add assertion
module tb_Buffering_Command_Byte_By_Byte_Parser;

    reg i_sys_clock;
    reg i_instruction_ready;
    reg [7:0] i_instruction_bits;

    wire o_is_cross_axis_command;
    wire o_is_single_axis_command;
    wire [7:0] o_command_bits;

    wire d_is_valid;
    wire [1:0] d_state;
    wire [4:0] d_buffered_count;

    always #(5) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, bits: 0x%2x",
            $time, i_sys_clock, i_instruction_ready, i_instruction_bits);
        $display("\toutput: cross axis: %b, single: %b, bits: 0x%2x",
            o_is_cross_axis_command, o_is_single_axis_command, o_command_bits);
        $display("\tdebug: state: %2b, count: %d",
            d_state, d_buffered_count);
    endtask

    task input_and_verify([167:0] data);
        static integer j;
        for (j = 0; j < 21; j = j + 1) begin
            @(negedge i_sys_clock);
            i_instruction_ready = 1'b1;
            i_instruction_bits = data[167:160];

            @(posedge i_sys_clock);
            displayAll();
            data = data << 8;
        end
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 0;
            i_instruction_ready = 0;
        end

        `TEST_CASE("cross axis command followed by single axis command") begin
            input_and_verify(168'h810001010001000000000000000000000000000000);
            input_and_verify(168'h8301FF000000011000000000000000000000000000);
        end

        `TEST_CASE("single axis command followed by single axis command") begin
            input_and_verify(168'h810001010001000000000000000000000000000000);
            input_and_verify(168'h8301FF000000011000000000000000000000000001);
            input_and_verify(168'h8301FF000000011000000000000000000000000002);
            @(negedge i_sys_clock);
            i_instruction_ready = 1'b0;
            @(posedge i_sys_clock);
            displayAll();
            @(posedge i_sys_clock);
            displayAll();
        end

        `TEST_CASE("single axis command followed by finishing command") begin
            input_and_verify(168'h810001010001000000000000000000000000000000);
            input_and_verify(168'h8301FF000000011000000000000000000000000001);
            input_and_verify(168'h82FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF);
            @(negedge i_sys_clock);
            i_instruction_ready = 1'b0;
            @(posedge i_sys_clock);
            displayAll();
            @(posedge i_sys_clock);
            displayAll();
        end

    end

    Buffering_Command_Byte_By_Byte_Parser test_instance (
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(i_instruction_ready),
        .i_instruction_bits(i_instruction_bits),
        .o_is_cross_axis_command(o_is_cross_axis_command),
        .o_is_single_axis_command(o_is_single_axis_command),
        .o_command_bits(o_command_bits),

        .d_state(d_state),
        .d_buffered_count(d_buffered_count)
    );
endmodule


