`include "vunit_defines.svh"

`timescale 1ns / 1 ps

module tb_Multiply_Simulated;
    localparam integer sys_clk_period_ns = 10;

    reg i_sys_clock;
    reg i_input_ready;
    reg [17:0] i_multiplicand;
    reg [10:0] i_multiplier;

    wire [28:0] o_product;
    wire [28:0] o_product_plus_multiplicand;

    wire d_is_under_work;
    wire [28:0] d_multiplicand;
    wire [10:0] d_multiplier;

    integer j;

    always #(sys_clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("clock: %b, w: %b, a: %029b, b: %011b, p: %029b p1: %29b", 
                 i_sys_clock, d_is_under_work, d_multiplicand, d_multiplier, o_product, o_product_plus_multiplicand);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 0;
            i_input_ready = 1;
            i_multiplicand = 0;
            i_multiplier = 0;
        end


        `TEST_CASE("should output correctly 1") begin

            @(negedge i_sys_clock);
            i_input_ready = 1;
            i_multiplicand = 18'h20001;
            i_multiplier = 11'h401;

            @(negedge i_sys_clock);
            i_input_ready = 0;

            for (j = 0; j < 12; j = j + 1) begin
                @(posedge i_sys_clock);
                displayAll();
            end
            `CHECK_EQUAL(o_product, 29'h20001 * 29'h401);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_product, 29'h20001 * 29'h401);
            `CHECK_EQUAL(o_product_plus_multiplicand, 29'h20001 * (29'h401 + 1));
        end


        `TEST_CASE("should output correctly 2") begin

            @(negedge i_sys_clock);
            i_input_ready = 1;
            i_multiplicand = 18'h3ffff;
            i_multiplier = 11'h7ff;

            @(negedge i_sys_clock);
            i_input_ready = 0;

            for (j = 0; j < 12; j = j + 1) begin
                @(posedge i_sys_clock);
                displayAll();
            end
            `CHECK_EQUAL(o_product, 29'h3ffff * 29'h7ff);

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_product, 29'h3ffff * 29'h7ff);
        end

    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Multiply_Simulated #(
       .M(18), .N(11)
    ) test_instance (
        .i_sys_clock(i_sys_clock),
        .i_input_ready(i_input_ready),
        .i_multiplicand(i_multiplicand),
        .i_multiplier(i_multiplier),
        .o_product(o_product),
        .o_product_plus_multiplicand(o_product_plus_multiplicand),
        
        .d_multiplicand(d_multiplicand),
        .d_multiplier(d_multiplier),
        .d_is_under_work(d_is_under_work)
    );
endmodule
