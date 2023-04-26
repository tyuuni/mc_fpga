`include "vunit_defines.svh"

`timescale 1ns / 1ns

// TODO: unit tests stuck after introducion of "config.vh"
module tb_SPI_Slave;
    localparam integer spi_clk_period_ns = 50;
    localparam integer sys_clk_period_ns = 10;

    reg sys_clock,
        spi_clock,
        spi_mosi,
        spi_slave_select;
    wire spi_miso;

    reg [7:0] mosi_data;

    wire rx_data_valid;
    wire [7:0] rx_data_byte;


    wire [3:0] d_sampled_spi_clock;
    wire d_sampled_slave_select;
    wire d_sampled_rx_bit;
    wire [3:0] d_recieved_data_count;
    wire d_is_under_tx_transmission;
    wire [3:0] d_transmitted_tx_bit_count;
    wire o_tx_acknowldged;

    reg i_tx_data_valid;
    reg [7:0] i_tx_data_bits;

    reg last_spi_clock;


    always #(sys_clk_period_ns / 2) sys_clock = ~sys_clock;
    always #(spi_clk_period_ns / 2) spi_clock = ~spi_clock;

    task displayAll();
        $display("time %0t: sys clock: %b, spi clock %b, mosi %b, spi ss %b", $time, sys_clock, spi_clock, spi_mosi, spi_slave_select);
        $display("\tspi rx -- sampled clk: %4b, cs: %b, rx_bit: %b, rx_cnt: %d, rx_data_valid %b, rx_data_byte %8b",
            d_sampled_spi_clock, d_sampled_slave_select, d_sampled_rx_bit, d_recieved_data_count, rx_data_valid, rx_data_byte);
        $display("\tspi tx -- valid: %b, bits: %4b, under tx: %b, tx cnt: %d, ack: %b, miso: %b",
            i_tx_data_valid, i_tx_data_bits, d_is_under_tx_transmission, d_transmitted_tx_bit_count, o_tx_acknowldged, spi_miso);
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
            i_tx_data_valid = 1'b0;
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

        `TEST_CASE("should send data and acknowledge correctly") begin
            i_tx_data_valid = 1'b1;
            spi_slave_select = 1'b0;
            i_tx_data_bits = 8'b11001001;
            displayAll();

            @(posedge spi_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b1);
            @(posedge spi_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b1);
            @(posedge spi_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b0);
            @(posedge spi_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b0);
            @(posedge spi_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b1);
            @(posedge spi_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b0);
            @(posedge spi_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b0);

            @(posedge spi_clock);
            displayAll();
            // 在最后一位发出的时候就可以通知其他模块准备好
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
            `CHECK_EQUAL(spi_miso, 1'b1);

            @(posedge sys_clock);
            displayAll();

            @(posedge sys_clock);
            displayAll();

            @(posedge sys_clock);
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);

            @(posedge sys_clock);
            displayAll();
            `CHECK_EQUAL(o_tx_acknowldged, 1'b1);

            @(posedge sys_clock);
            `CHECK_EQUAL(o_tx_acknowldged, 1'b0);
        end
    end

    SPI_Slave spi_instance (
        .i_sys_clock(sys_clock),          // FPGA Clock
        .i_tx_data_valid(i_tx_data_valid),
        .i_tx_data_bits(i_tx_data_bits),
        .o_tx_acknowldged(o_tx_acknowldged),
        .o_rx_data_valid(rx_data_valid),      // Data Valid pulse (1 clock cycle)
        .o_rx_data_bits(rx_data_byte),  // Byte received on MOSI

        .i_spi_clock(spi_clock),
        .o_spi_miso(spi_miso),
        .i_spi_mosi(spi_mosi),
        .i_spi_slave_select(spi_slave_select),

        .d_sampled_spi_clock(d_sampled_spi_clock),
        .d_sampled_slave_select(d_sampled_slave_select),
        .d_sampled_rx_bit(d_sampled_rx_bit),
        .d_recieved_rx_data_count(d_recieved_data_count),
        .d_is_under_tx_transmission(d_is_under_tx_transmission),
        .d_transmitted_tx_bit_count(d_transmitted_tx_bit_count)
    );

endmodule