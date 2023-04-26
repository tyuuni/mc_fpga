`include "vunit_defines.svh"

`timescale 1ns / 10 ps

// TODO: make this work
module tb_Sin;
    reg i_sys_clock;
    reg i_reset;
    reg i_alpha_ready;
    reg [19:0] i_alpha_bits;
    wire o_ready;
    wire [36:0] o_bits;

    wire [36:0] o_multiplier;
    wire [36:0] o_multiplicand;
    reg [72:0] i_product;

    wire [64:0] o_addend1;
    wire [64:0] o_addend2;
    reg [64:0] i_sum;

    always #(10) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, ready: %b, bits: 0x%5x, o_ready: %b, o_bits: 0x%9x",
            $time, i_sys_clock, i_alpha_ready, i_alpha_bits, o_ready, o_bits);
        $display("\tmul: (%s%d)x(%s%d)=%s%d",
            o_multiplier[36] ? "-" : "+", o_multiplier[35:0], o_multiplicand[36] ? "-" : "+", o_multiplicand[35:0],
            i_product[72] ? "-" : "+", i_product[71:0]);
        $display("\tadd: (%s%d)+(%s%d)=%s%d",
            o_addend1[64] ? "-" : "+", o_addend1[63:0], o_addend2[64] ? "-" : "+", o_addend2[63:0],
            i_sum[64] ? "-" : "+", i_sum[63:0]);
    endtask

    `TEST_SUITE begin

        // `TEST_CASE_SETUP begin
        //     i_reset = 1;
        //     #15;
        //     i_reset = 0;
        //     #100;
        // end
        //
        // `TEST_CASE("sin 0") begin
        //     @(negedge i_sys_clock);
        //     i_alpha_ready = 1;
        //     i_alpha_bits = 0;
        //
        //     @(negedge i_sys_clock);
        //     i_alpha_ready = 0;
        //
        //     @(posedge i_sys_clock);
        //     displayAll();
        //
        //     @(posedge i_sys_clock);
        //     displayAll();
        //
        //     @(posedge i_sys_clock);
        //     displayAll();
        //
        //     @(posedge i_sys_clock);
        //     displayAll();
        //
        //     @(posedge i_sys_clock);
        //     displayAll();
        //
        // end

    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Sin test_instance (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_alpha_ready(i_alpha_ready),
        .i_alpha_bits(i_alpha_bits),
        .o_ready(o_ready),
        .o_bits(o_bits),

        .o_multiplier(o_multiplier),
        .o_multiplicand(o_multiplicand),
        .i_product(i_product),

        .o_addend1(o_addend1),
        .o_addend2(o_addend2),
        .i_sum(i_sum)
    );
endmodule


