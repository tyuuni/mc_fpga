`include "vunit_defines.svh"

`timescale 1ns / 10 ps

module tb_Signed_True_Form_Multiplier_36x36;
    reg [35:0] i_mulplier;
    reg [35:0] i_multiplicand;
    wire [71:0] o_product;

    task displayAll();
        $display("(%s%d)x(%s%d)=%s%d",
            i_mulplier[35] ? "-" : "+", i_mulplier[34:0], i_multiplicand[35] ? "-" : "+", i_multiplicand[34:0],
            o_product[71] ? "-" : "+", o_product[70:0]);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_mulplier = 0;
            i_multiplicand = 0;
        end

        `TEST_CASE("1x2") begin
            i_mulplier = 36'h000000001;
            i_multiplicand = 36'h000000002;

            #100
            displayAll();
            `CHECK_EQUAL(o_product, 72'h2);
        end

    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Signed_True_Form_Multiplier_36x36 test_instance (
        .i_mulplier(i_mulplier),
        .i_multiplicand(i_multiplicand),
        .o_product(o_product)
    );
endmodule

