

module SPI_Replier (
    input i_sys_clock,
    input i_reply_data_ready,
    input [31:0] i_reply_data_bits,
    output o_spi_tx_ready,
    output [7:0] o_spi_tx_bits,
    input i_spi_tx_acknowledged,

    output [1:0] d_sent_byte_count
);

    // 接到数据即往外传输第一个byte
    reg is_under_tx_transmission;
    reg [1:0] sent_byte_count;
    reg [31:0] reply_data_bits;

    assign d_sent_byte_count = sent_byte_count;

    assign o_spi_tx_bits = reply_data_bits[31:24];
    assign o_spi_tx_ready = is_under_tx_transmission;

    initial begin
        is_under_tx_transmission <= 1'b1;
        sent_byte_count <= 2'b00;
        reply_data_bits <= 32'h12345678;
    end

    always @(posedge i_sys_clock) begin
        // 当处于向spi传输数据的时候忽略新的数据
        if (is_under_tx_transmission) begin
            if (i_spi_tx_acknowledged) begin
                reply_data_bits <= {reply_data_bits[23:0], 8'b00};
                if (sent_byte_count == 2'b11) begin
                    sent_byte_count <= 2'b00;
                    is_under_tx_transmission <= 1'b0;
                end else begin
                    sent_byte_count <= sent_byte_count + 1;
                end
            end
        end else begin
            if (i_reply_data_ready) begin
                is_under_tx_transmission <= 1'b1;
                sent_byte_count <= 2'b00;
                reply_data_bits <= i_reply_data_bits;
            end
        end
    end

endmodule