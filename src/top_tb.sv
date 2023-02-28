`include "vunit_defines.svh"

module top_tb;
    localparam integer clk_period_ns = 10;
    reg clk;
    reg resetn;
    reg d;
    wire q;

    `TEST_SUITE begin


        `TEST_CASE_SETUP begin
            clk <= 0;
            resetn <= 0;
        end

        `TEST_CASE("should set when reset = 0") begin
            #(clk_period_ns / 2 * 1ns)
            d <= 1;
            wait (clk == 1'b1);
            #(clk_period_ns / 2 * 1ns)
            d <= 0;
            wait (clk == 1'b0);
            `CHECK_EQUAL(d, 0);
            `CHECK_EQUAL(q, 1);
        end

        `TEST_CASE("should not set when reset = 1 ") begin
            #(clk_period_ns / 2 * 1ns)
            d <= 1;
            resetn <= 1;
            wait (clk == 1'b1);
            #(clk_period_ns / 2 * 1ns)
            resetn <= 0;
            wait (clk == 1'b0);
            `CHECK_EQUAL(d, 1);
            `CHECK_EQUAL(q, 0);
        end
    end

    always begin
        #(clk_period_ns * 1ns) clk <= ~clk;
    end

    // Instantiate the design
    top test(.clk(clk),
        .reset(resetn),
        .d(d),
        .q(q));
endmodule
