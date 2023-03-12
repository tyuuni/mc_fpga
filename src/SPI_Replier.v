

module SPI_Replier (
    input i_sys_clock,
    input i_reply_data_ready,
    input [31:0] i_reply_data_bits,
    output o_spi_tx_ready,
    output [7:0] o_spi_tx_bits,
    input i_spi_tx_acknowledged,

    output [2:0] d_sent_byte_count
);

    // 接到数据即往外传输第一个byte。另外手动控制count减一操作，节省个加法器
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
                case (sent_byte_count)
                    2'b00: begin
                        sent_byte_count <= 2'b01;
                        reply_data_bits[31:24] <= {reply_data_bits[23:16]};
                    end
                    2'b01: begin
                        sent_byte_count <= 2'b10;
                        reply_data_bits[31:24] <= {reply_data_bits[15:8]};
                    end
                    2'b10: begin
                        sent_byte_count <= 2'b11;
                        reply_data_bits[31:24] <= {reply_data_bits[7:0]};
                    end
                    default : begin
                        sent_byte_count <= 2'b00;
                        is_under_tx_transmission <= 1'b0;
                    end
                endcase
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