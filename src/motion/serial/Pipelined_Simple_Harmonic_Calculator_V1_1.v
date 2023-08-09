/**
 * TODO: 目前只是流水式计算，完全流水线实现需要额外资源。
 * 计算Asin(ωt+φ₀)+P₀
 */
module Pipelined_Simple_Harmonic_Calculator_V1_1 (
    input i_sys_clock,
    input i_calculate,
    input i_t_overflows,
    input [31:0] i_unsigned_t,
    input [36:0] i_amplitude_bits,
    input [21:0] i_omega_bits,
    input [17:0] i_phi0_bits,
    input [36:0] i_p0_bits,
    input [31:0] i_output_when_t_overflows,

    output reg o_ready,
    output [36:0] o_bits,

    output [36:0] o_multipler,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum
);

    reg [17:0] alpha;

    localparam STAGE_PREPAGE_ALPHA_1 = 0;
    localparam STAGE_PREPAGE_ALPHA_2 = 1;
    localparam STAGE_CALCULATE_SIN_VALUE = 2;
    localparam STAGE_CALCULATE_MULTIPLICATION = 3;
    localparam STAGE_CALCULATE_SUM = 4;

    reg is_under_calculation;
    reg [2:0] outer_stage;

    localparam STAGE_AWAITING_ROM_RESULT = 0;
    localparam STAGE_SIN_PREPARE_BITS = 1;
    localparam STAGE_SIN_19_9_X_COS_8_0 = 2;
    localparam STAGE_SIN_19_9_PLUS_HALF_PI_X_SIN_8_0 = 3;

    reg is_calculating_sin;
    reg [1:0] inner_stage;

    reg [64:0] addend1;
    reg [64:0] addend2;
    reg [36:0] multiplier;
    reg [36:0] multiplicand;

    assign o_bits = addend1[64:28];
    assign o_addend1 = addend1;
    assign o_addend2 = addend2;
    assign o_multipler = multiplier;
    assign o_multiplicand = multiplicand;

    wire [17:9] half_pi_minus_alpha = ~alpha[17:9] + 1;

    wire is_sin_of_higher_bits_1 = alpha[17:9] == 0;
    wire is_cosin_of_lower_bits_1 = alpha[8:0] == 0;

    wire [35:0] sin_of_higher_bits;
    wire [35:0] cosin_of_lower_bits;
    wire [35:0] sin_of_lower_bits;

    always @(posedge i_sys_clock) begin
        if (i_calculate) begin
            if (i_t_overflows) begin
                o_ready <= 1;
                addend1 <= { i_output_when_t_overflows[31], 5'd0, i_output_when_t_overflows[30:0], 28'd0 };
            end else begin
                is_under_calculation <= 1'b1;
                outer_stage <= STAGE_PREPAGE_ALPHA_1;
                multiplier <= {15'd0, i_omega_bits};
                multiplicand <= {5'd0, i_unsigned_t};
            end
        end
        if (is_under_calculation) begin
            if (is_calculating_sin) begin
                inner_stage <= inner_stage + 1;
                case (inner_stage)
                    STAGE_SIN_PREPARE_BITS: begin
                        multiplier <= { 1'b0, sin_of_higher_bits };
                        multiplicand <= { 1'b0, cosin_of_lower_bits };
                    end
                    STAGE_SIN_19_9_X_COS_8_0: begin
                        addend1 <= {
                            1'b0,
                            is_cosin_of_lower_bits_1 ? { multiplier[35:0], 28'd0 }: i_product[71:8]
                            };
                        multiplier <= {1'b0, sin_of_higher_bits};
                        multiplicand <= {1'b0, sin_of_lower_bits};
                    end
                    STAGE_SIN_19_9_PLUS_HALF_PI_X_SIN_8_0: begin
                        addend2 <= {
                            1'b0,
                            is_sin_of_higher_bits_1 ? { sin_of_lower_bits, 28'd0 } : i_product[71:8]
                            };
                        is_calculating_sin <= 1'b0;
                    end
                endcase
            end else begin
                case (outer_stage)
                    STAGE_PREPAGE_ALPHA_1: begin
                        // 舍掉6位
                        addend1 <= { 1'b0, 6'd0, i_product[63:6] };
                        addend2 <= { 47'd0, i_phi0_bits };
                        outer_stage <= STAGE_PREPAGE_ALPHA_2;
                    end
                    STAGE_PREPAGE_ALPHA_2: begin
                        alpha <= i_sum[17:0];
                        if (i_sum[18]) begin
                            multiplier <= { 1'b0, 1'b1, 35'd0 };
                            outer_stage <= STAGE_CALCULATE_MULTIPLICATION;
                            multiplicand <= i_amplitude_bits;
                        end else begin
                            outer_stage <= STAGE_CALCULATE_SIN_VALUE;
                            is_calculating_sin <= 1'b1;
                            inner_stage <= STAGE_AWAITING_ROM_RESULT;
                        end
                    end
                    STAGE_CALCULATE_SIN_VALUE: begin
                        outer_stage <= STAGE_CALCULATE_MULTIPLICATION;
                        multiplier <= { 1'b0, 1'b0, i_sum[63:29] };
                        multiplicand <= i_amplitude_bits;
                    end
                    STAGE_CALCULATE_MULTIPLICATION: begin
                        addend1 <= { i_product[72], i_product[70:35], 28'd0 };
                        addend2 <= { i_p0_bits, 28'd0 };
                        outer_stage <= STAGE_CALCULATE_SUM;
                    end
                    STAGE_CALCULATE_SUM: begin
                        addend1 <= i_sum;
                        o_ready <= 1'b1;
                        is_under_calculation <= 1'b0;
                    end
                endcase
            end
        end
        if (o_ready) begin
            o_ready <= 1'b0;
        end
    end

    Sine_Table_9Bits table1 (
        .Address(!is_calculating_sin || inner_stage == STAGE_AWAITING_ROM_RESULT ? alpha[17:9] : half_pi_minus_alpha[17:9]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(1'b0),
        .Q(sin_of_higher_bits)
    );

    Cosine_Table_Next_9Bits lower_bits_cos_table (
        .Address(alpha[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(1'b0),
        .Q(cosin_of_lower_bits));

    Sine_Table_Next_9Bits lower_bits_sin_table (
        .Address(alpha[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(1'b0),
        .Q(sin_of_lower_bits)
    );
endmodule