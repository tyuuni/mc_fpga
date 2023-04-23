
/**
 * 输入弧度值域[0, 2π)映射为[0, 2^19)
 * 输出第一位为符号位，值域[0,1]映射为[0, 0x800000000]
 * 计算方式：
 * sin(α[19:0])=sin(α[19:9]+α[8:0])
 *             =sin(α[19:9])cos(α[8:0])+cos(α[19:9])sin(α[8:0])
 *             =sin(α[19:9])cos(α[8:0])+sin(α[19:9]+π/2)sin(α[8:0])
 * TODO: 目前频率较慢，可以直接一个时钟后使用加法结果
*/
module Sin(
    input i_sys_clock,
    input i_reset,
    input i_alpha_ready,
    input [19:0] i_alpha_bits,
    output reg o_ready,
    output [36:0] o_bits,

    output [36:0] o_multiplier,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum
);
    localparam STAGE_SIN_19_9_X_COS_8_0 = 0;
    localparam STAGE_SIN_19_9_PLUS_HALF_PI_X_SIN_8_0 = 1;
    localparam STAGE_SUM = 2;
    reg [19:0] alpha;
    reg is_under_calculation;
    reg [1:0] stage;

    reg [64:0] left_part;
    reg [64:0] right_part;
    reg [36:0] result;

    assign o_addend1 = left_part;
    assign o_addend2 = right_part;
    assign o_bits = result;

    wire [19:18] alpha_plus_half_pi = alpha[19:18] + 1;
    wire [1:0] quadrant_bits = stage == STAGE_SIN_19_9_X_COS_8_0 ? alpha[19:18] : alpha_plus_half_pi;
    wire sign_of_higher_bits = quadrant_bits == 2'd3;
    wire is_sin_of_higher_bits_1 = (quadrant_bits == 2'd1 || quadrant_bits == 2'd3) && alpha[17:9] == 0;
    wire is_cosin_of_lower_bits_1 = alpha[8:0] == 0;

    wire [35:0] sin_of_higher_bits;
    wire [35:0] cosin_of_lower_bits;
    wire [35:0] sin_of_lower_bits;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_calculation <= 1'b0;
        end
        if (i_alpha_ready) begin
            alpha <= i_alpha_bits;
            is_under_calculation <= 1'b1;
            stage <= STAGE_SIN_19_9_X_COS_8_0;
        end
        if (is_under_calculation) begin
            case (stage)
                STAGE_SIN_19_9_X_COS_8_0: begin
                    stage <= STAGE_SIN_19_9_PLUS_HALF_PI_X_SIN_8_0;
                    if (is_sin_of_higher_bits_1) begin
                        if (is_cosin_of_lower_bits_1) begin
                            is_under_calculation <= 1'b0;
                            o_ready <= 1'b1;
                        end
                        left_part <= {
                            sign_of_higher_bits,
                            is_cosin_of_lower_bits_1 ? 1'b1 : 1'b0,
                            is_cosin_of_lower_bits_1 ? 62'd0 : { cosin_of_lower_bits, 27'd0 }
                            };
                    end else begin
                        left_part <= {
                            sign_of_higher_bits, 1'b0,
                            is_cosin_of_lower_bits_1 ? { sin_of_higher_bits, 27'd0 }: i_product[71:10]
                            };
                    end
                end
                STAGE_SIN_19_9_PLUS_HALF_PI_X_SIN_8_0: begin
                    stage <= STAGE_SUM;
                    right_part <= {
                        sign_of_higher_bits, 1'b0,
                        is_sin_of_higher_bits_1 ? {sin_of_lower_bits, 27'd0} : i_product[71:10]
                        };
                end
                STAGE_SUM: begin
                    is_under_calculation <= 1'b0;
                    o_ready <= 1'b1;
                    result <= i_sum[64:28];
                end
            endcase
        end

        if (o_ready) begin
            o_ready <= 1'b0;
        end
    end

    Sine_Table_9Bits table1 (
        .Address(alpha[17:9]),
        .OutClock(i_sys_clock),
        .OutClockEn(is_under_calculation),
        .Reset(i_reset),
        .Q(sin_of_higher_bits)
    );

    Cosine_Table_Next_9Bits lower_bits_cos_table (
        .Address(alpha[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(is_under_calculation),
        .Reset(i_reset),
        .Q(cosin_of_lower_bits));

    Sine_Table_Next_9Bits lower_bits_sin_table (
        .Address(alpha[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(is_under_calculation),
        .Reset(i_reset),
        .Q(sin_of_lower_bits)
    );

    assign o_multiplier = {1'b0, sin_of_higher_bits};
    assign o_multiplicand =  { 1'b0, stage[0] == STAGE_SIN_19_9_X_COS_8_0 ? cosin_of_lower_bits : sin_of_lower_bits };
endmodule
