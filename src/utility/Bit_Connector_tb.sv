`include "vunit_defines.svh"

`timescale 1ns / 1 ps

module tb_Bit_Connector;
    localparam integer sys_clk_period_ns = 10;

    reg i_sys_clock;
    reg i_ready;
    reg d_initial;
    reg i_bit;

    wire o_ready;
    wire [8:0] o_bits;

    wire [3:0] d_count;

    integer j;

    always #(sys_clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("clock: %b, ready: %b, bits: %b", i_sys_clock, i_ready, i_bit);
        $display("\toutput: ready: %b, bits: %09b", o_ready, o_bits);
        $display("\tdebug: count: %x", d_count);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 0;
            d_initial = 1;
            i_ready = 0;
            i_bit = 0;
            #(sys_clk_period_ns);
            d_initial = 0;
        end

        `TEST_CASE("should set count correctly") begin


            @(negedge i_sys_clock);
            i_ready = 1;

            @(posedge i_sys_clock);
            displayAll();

            @(negedge i_sys_clock);
            i_ready = 0;

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(d_count, 7);
        end

        `TEST_CASE("should output correctly") begin

            @(posedge i_sys_clock);

            for (j = 0; j < 9; j = j + 1) begin
                @(negedge i_sys_clock);
                i_ready = 1'b1;
                i_bit = ~i_bit;

                @(posedge i_sys_clock);
                displayAll();
                `CHECK_EQUAL(o_ready, 1'b0);
            end

            @(negedge i_sys_clock);
            i_ready = 1'b0;
            i_bit = i_bit + 1;
            displayAll();

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_ready, 1'b1);
            `CHECK_EQUAL(o_bits, 9'b101010101);
        end

    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Bit_Connector #(
        .N(9)
    ) test_instance (
        .i_sys_clock(i_sys_clock),
        .i_ready(i_ready),
        .i_bit(i_bit),
        .o_ready(o_ready),
        .o_bits(o_bits),

        .d_initial(d_initial),
        .d_count(d_count)
    );
endmodule

