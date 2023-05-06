
/**
 * 输入弧度值域[0, π/2)映射为[0, 2¹⁸]
 * 值域[0,1)映射为[0, 0x800000000)
 * 计算方式：α=2¹⁸时，特判输出
 * sin(α[17:0])=sin(α[17:9]+α[8:0])
 *             =sin(α[17:9])cos(α[8:0])+cos(α[17:9])sin(α[8:0])
 *             =sin(α[17:9])cos(α[8:0])+sin(π/2-α[17:9])sin(α[8:0])
*/
module Sin(
    input i_sys_clock,
    input i_reset,
    input i_alpha_ready,
    input [18:0] i_alpha_bits,
    output reg o_ready,
    output [35:0] o_bits,

    output [36:0] o_multiplier,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum
);
    localparam STAGE_AWAITING_ROM_RESULT = 0;
    localparam STAGE_SIN_19_9_X_COS_8_0 = 1;
    localparam STAGE_SIN_19_9_PLUS_HALF_PI_X_SIN_8_0 = 2;
    localparam STAGE_FINAL_SUM = 3;
    reg is_under_calculation;
    reg [1:0] stage;

    reg [63:0] left_part;
    reg [63:0] right_part;

    reg [35:0] multiplier;
    reg [35:0] multiplicand;

    assign o_addend1 = { 1'b0, left_part };
    assign o_addend2 = { 1'b0, right_part };

    reg result_is_1;

    assign o_bits = { result_is_1, left_part[63:29] };

    wire [17:9] half_pi_minus_alpha = ~i_alpha_bits[17:9] + 1;

    wire is_sin_of_higher_bits_1 = i_alpha_bits[17:9] == 0;
    wire is_cosin_of_lower_bits_1 = i_alpha_bits[8:0] == 0;

    wire [35:0] sin_of_higher_bits;
    wire [35:0] cosin_of_lower_bits;
    wire [35:0] sin_of_lower_bits;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_calculation <= 0;
        end
        if (i_alpha_ready) begin
            if (i_alpha_bits[18]) begin
                o_ready <= 1;
                result_is_1 <= 1;
                left_part <= 0;
            end else begin
                is_under_calculation <= 1'b1;
                result_is_1 <= 0;
                stage <= STAGE_AWAITING_ROM_RESULT;
            end
        end
        if (is_under_calculation) begin
            stage <= stage + 1;
            case (stage)
                STAGE_AWAITING_ROM_RESULT: begin
                    multiplier <= sin_of_higher_bits;
                    multiplicand <= cosin_of_lower_bits;
                end
                STAGE_SIN_19_9_X_COS_8_0: begin
                    left_part <= {
                        is_cosin_of_lower_bits_1 ? { multiplier, 28'd0 }: i_product[71:8]
                        };
                    multiplier <= sin_of_higher_bits;
                    multiplicand <= sin_of_lower_bits;
                end
                STAGE_SIN_19_9_PLUS_HALF_PI_X_SIN_8_0: begin
                    right_part <= {
                        is_sin_of_higher_bits_1 ? { sin_of_lower_bits , 28'd0} : i_product[71:8]
                        };
                end
                STAGE_FINAL_SUM: begin
                    is_under_calculation <= 1'b0;
                    o_ready <= 1'b1;
                    left_part <= i_sum;
                end
            endcase
        end
        if (o_ready) begin
            o_ready <= 1'b0;
        end
    end

    Sine_Table_9Bits table1 (
        .Address(!is_under_calculation ? i_alpha_bits[17:9] : half_pi_minus_alpha[17:9]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(i_reset),
        .Q(sin_of_higher_bits)
    );

    Cosine_Table_Next_9Bits lower_bits_cos_table (
        .Address(i_alpha_bits[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(i_reset),
        .Q(cosin_of_lower_bits));

    Sine_Table_Next_9Bits lower_bits_sin_table (
        .Address(i_alpha_bits[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(i_reset),
        .Q(sin_of_lower_bits)
    );

    assign o_multiplier = { 1'b0, multiplier };
    assign o_multiplicand =  { 1'b0, multiplicand };
endmodule
