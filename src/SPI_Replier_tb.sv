`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_SPI_Replier;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock;

    reg i_reply_data_ready;
    reg [31:0] i_reply_data_bits;
    wire o_spi_data_ready;
    wire [7:0] o_spi_data_bits;
    reg i_spi_tx_acknowledged;
    wire [2:0] d_sent_byte_count;

    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, in ready: %b, in bits: 0x%8x, \n\tout ready: %b, out bits: 0x%2x, ack: %b, count: %2b",
            $time, sys_clock, i_reply_data_ready, i_reply_data_bits, o_spi_data_ready, o_spi_data_bits, i_spi_tx_acknowledged, d_sent_byte_count);
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            sys_clock = 1'b0;
        end

        `TEST_CASE("should output correctly") begin
            // 跳过初始magic number. TODO: 用宏定义控制
            i_spi_tx_acknowledged = 1'b1;
            wait (o_spi_data_ready == 1'b0);

            @(negedge sys_clock)
            i_reply_data_ready = 1'b1;
            i_reply_data_bits = 32'h12345678;
            i_spi_tx_acknowledged = 1'b0;
            @(posedge sys_clock)
            displayAll();
            @(negedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h12);
            i_reply_data_ready = 1'b0;
            @(posedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h12);
            @(posedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h12);
            @(negedge sys_clock)
            i_spi_tx_acknowledged = 1'b1;
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h12);
            @(posedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h12);
            @(posedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h34);
            @(posedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h56);
            @(posedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b1);
            `CHECK_EQUAL(o_spi_data_bits, 8'h78);
            @(posedge sys_clock)
            displayAll();
            `CHECK_EQUAL(o_spi_data_ready, 1'b0);
        end
    end

    SPI_Replier test_instance (
        .i_sys_clock(sys_clock),
        .i_reply_data_ready(i_reply_data_ready),
        .i_reply_data_bits(i_reply_data_bits),
        .o_spi_tx_ready(o_spi_data_ready),
        .o_spi_tx_bits(o_spi_data_bits),
        .i_spi_tx_acknowledged(i_spi_tx_acknowledged),
        .d_sent_byte_count(d_sent_byte_count)
    );

endmodule