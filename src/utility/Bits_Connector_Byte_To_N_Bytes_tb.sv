`include "vunit_defines.svh"

`timescale 1ns / 1 ps

module tb_Bits_Connector_Byte_To_N_Bytes;
    localparam integer sys_clk_period_ns = 10;

    reg i_sys_clock;
    reg i_data_ready;
    reg i_reset;
    reg [7:0] i_data_bits;

    wire o_data_ready;
    wire [63:0] o_data_bits;

    wire [3:0] d_count;

    integer j;

    always #(sys_clk_period_ns / 2) i_sys_clock = ~i_sys_clock;

    task displayAll();
        $display("clock: %b, ready: %b, bits: %02x", i_sys_clock, i_data_ready, i_data_bits);
        $display("\toutput: ready: %b, bits: %016x", o_data_ready, o_data_bits);
        $display("\tdebug: count: %d", d_count);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            i_sys_clock = 0;
            i_reset = 0;
            i_data_ready = 0;
            i_data_bits = 0;
            #2;
        end

        `TEST_CASE("should output correctly") begin
            @(posedge i_sys_clock);
            i_reset = 1'b1;

            @(posedge i_sys_clock);
            i_reset = 1'b0;

            @(posedge i_sys_clock);

            for (j = 0; j < 8; j = j + 1) begin
                @(negedge i_sys_clock);
                i_data_ready = 1'b1;
                i_data_bits = i_data_bits + 1;

                @(posedge i_sys_clock);
                displayAll();
                `CHECK_EQUAL(o_data_ready, 1'b0);
                `CHECK_EQUAL(d_count, j);
            end

            @(negedge i_sys_clock);
            i_data_ready = 1'b1;
            i_data_bits = i_data_bits + 1;
            displayAll();

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_data_ready, 1'b1);
            `CHECK_EQUAL(o_data_bits, 64'h0102030405060708);
            `CHECK_EQUAL(d_count, 8);

            @(negedge i_sys_clock);
            i_data_ready = 1'b0;
            i_data_bits = i_data_bits + 1;
            displayAll();

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_data_ready, 1'b0);
            `CHECK_EQUAL(d_count, 1);

            @(negedge i_sys_clock);
            displayAll();

            @(posedge i_sys_clock);
            displayAll();
            `CHECK_EQUAL(o_data_ready, 1'b0);
            `CHECK_EQUAL(d_count, 1);
        end

    end

    GSR GSR_INST (.GSR(1'b1));
    PUR PUR_INST (.PUR(1'b1));

    Bits_Connector_Byte_To_N_Bytes #(.N(8)) test_instance (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),

        .i_data_ready(i_data_ready),
        .i_data_bits(i_data_bits),

        .o_data_ready(o_data_ready),
        .o_data_bits(o_data_bits),

        .d_count(d_count)
    );
endmodule

