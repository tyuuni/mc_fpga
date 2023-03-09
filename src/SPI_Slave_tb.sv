`include "vunit_defines.svh"

`timescale 1ns / 1ns

module tb_SPI_Slave;
    localparam integer spi_clk_period_ns = 50;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock,
        spi_clock,
        spi_mosi,
        spi_slave_select;

    reg [7:0] mosi_data;

    wire rx_data_valid;
    wire [7:0] rx_data_byte;


    wire [3:0] d_sampled_spi_clock;
    wire d_sampled_slave_select;
    wire d_sampled_rx_bit;
    wire [3:0] d_recieved_data_count;
    reg last_spi_clock;


    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;
    always #(spi_clk_period_ns / 2) spi_clock = ~spi_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, spi clock %b, mosi %b, spi ss %b", $time, sys_clock, spi_clock, spi_mosi, spi_slave_select);
        $display("\tsampled: clk: %4b, cs: %b, rx_bit: %b, rx_cnt: %4b, rx_data_valid %b, rx_data_byte %8b",
            d_sampled_spi_clock, d_sampled_slave_select, d_sampled_rx_bit, d_recieved_data_count, rx_data_valid, rx_data_byte);
    endtask

    task send_mosi(input [7:0] data);
        static reg [3:0] count = 0;
        do begin
            #(sys_clk_period_ns / 2)
            if (spi_clock && !last_spi_clock) begin
                spi_slave_select = 0;
                spi_mosi = data[7];
                data = {data[6:0], data[7]};
                last_spi_clock = 1'b1;
            end
            if (~spi_clock && last_spi_clock) begin
                last_spi_clock = 1'b0;
                count = count + 1;
            end
            displayAll();
        end while (count < 8);
        spi_slave_select = 1;
    endtask

    `TEST_SUITE begin

        `TEST_CASE_SETUP begin
            #(sys_clk_period_ns / 2)
            sys_clock = 1'b0;
            spi_clock = 1'b0;
            mosi_data = 8'b00000000;
            spi_slave_select = 1'b1;
            last_spi_clock = 1'b0;
            $timeformat(-9, 2, " ns", 20);
        end

        `TEST_CASE("should recieve data and output correctly") begin
            send_mosi(8'b10001010);
            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(rx_data_valid, 1'b1);
            `CHECK_EQUAL(rx_data_byte, 8'b10001010);
            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(rx_data_valid, 1'b0);
        end
    end

    SPI_Slave spi_instance (
        .i_sys_clock(sys_clock),          // FPGA Clock
        .o_rx_data_valid(rx_data_valid),      // Data Valid pulse (1 clock cycle)
        .o_rx_data_byte(rx_data_byte),  // Byte received on MOSI

        .i_spi_clock(spi_clock),
        .o_spi_miso(),
        .i_spi_mosi(spi_mosi),
        .i_spi_slave_select(spi_slave_select),

        .d_sampled_spi_clock(d_sampled_spi_clock),
        .d_sampled_slave_select(d_sampled_slave_select),
        .d_sampled_rx_bit(d_sampled_rx_bit),
        .d_recieved_data_count(d_recieved_data_count)
    );

endmodule