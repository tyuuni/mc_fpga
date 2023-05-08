/**
 * TODO: 目前只是流水式计算，完全流水线实现需要额外资源。
 * 计算Asin(ωt+φ₀)+P₀, 其中φ(t)=ωt+φ₀使用差分计算φ(t+1)=φ(t)+ω
 */
module Pipelined_Simple_Harmonic_Calculator (
    input i_sys_clock,
    input i_reset,
    input i_data_ready,
    input [36:0] i_amplitude_bits,
    input [17:0] i_omega_bits,
    input [18:0] i_phi_t_bits,
    input [36:0] i_p0_bits,
    output [18:0] o_phi_next_bits,

    output reg o_ready,
    output [36:0] o_bits,

    output [36:0] o_multipler,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum
);

    reg [18:0] alpha;
    assign o_phi_next_bits = alpha;

    localparam STAGE_PREPAGE_ALPHA = 0;
    localparam STAGE_CALCULATE_SIN_VALUE = 1;
    localparam STAGE_CALCULATE_MULTIPLICATION = 2;
    localparam STAGE_CALCULATE_SUM = 3;

    reg is_under_calculation;
    reg [1:0] outer_stage;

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
        if (i_reset) begin
            is_under_calculation <= 0;
            is_calculating_sin <= 0;
            outer_stage <= STAGE_PREPAGE_ALPHA;
            o_ready <= 0;
        end
        if (i_data_ready) begin
            is_under_calculation <= 1'b1;
            outer_stage <= STAGE_PREPAGE_ALPHA;
            addend1 <= {1'b0, 45'd0, i_phi_t_bits};
            addend2 <= {1'b0, 46'd0, i_omega_bits};
        end else if (is_under_calculation) begin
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
                    STAGE_PREPAGE_ALPHA: begin
                        alpha <= i_sum[18:0];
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
        .Reset(i_reset),
        .Q(sin_of_higher_bits)
    );

    Cosine_Table_Next_9Bits lower_bits_cos_table (
        .Address(alpha[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(i_reset),
        .Q(cosin_of_lower_bits));

    Sine_Table_Next_9Bits lower_bits_sin_table (
        .Address(alpha[8:0]),
        .OutClock(i_sys_clock),
        .OutClockEn(1'b1),
        .Reset(i_reset),
        .Q(sin_of_lower_bits)
    );
endmodule