/**
 * TODO: 目前只是流水式计算，完全流水线实现需要额外资源。
 * 计算Asin(ωt+φ₀)+P₀, 其中φ(t)=ωt+φ₀使用差分计算φ(t+1)=φ(t)+ω
 */
module Pipelined_Simple_Harmonic_Calculator (
    input i_sys_clock,
    input i_reset,
    input i_data_ready,
    input [36:0] i_amplitude_bits,
    input [19:0] i_omega_bits,
    input [19:0] i_phi_t_bits,
    input [36:0] i_p0_bits,
    output [19:0] o_phi_next_bits,

    output reg o_ready,
    output [36:0] o_bits,

    output [36:0] o_multipler,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum
);
    reg is_under_calculation;
    reg [19:0] alpha;
    reg [19:0] omega;
    reg [36:0] amplitude;
    reg [36:0] result;
    reg [36:0] sin_value;

    wire submodule_calculated;
    wire [36:0] submodule_result;

    assign o_bits = result;
    assign o_phi_next_bits = alpha;

    reg [1:0] stage;
    reg should_start_submodule;
    localparam STAGE_PREPAGE_ALPHA = 0;
    localparam STAGE_CALCULATE_SIN_VALUE = 1;
    localparam STAGE_CALCULATE_MULTIPLICATION = 2;
    localparam STAGE_CALCULATE_SUM = 3;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_calculation <= 0;
            stage <= STAGE_PREPAGE_ALPHA;
            o_ready <= 0;
        end
        if (i_data_ready) begin
            is_under_calculation <= 1'b1;
            stage <= STAGE_PREPAGE_ALPHA;
            alpha <= i_phi_t_bits;
            omega <= i_omega_bits;
            amplitude <= i_amplitude_bits;
            result <= i_p0_bits;
        end else if (is_under_calculation) begin
            case (stage)
                STAGE_PREPAGE_ALPHA: begin
                    should_start_submodule <= 1'b1;
                    alpha <= i_sum[19:0];
                    stage <= STAGE_CALCULATE_SIN_VALUE;
                end
                STAGE_CALCULATE_SIN_VALUE: begin
                    should_start_submodule <= 1'b0;
                    if (submodule_calculated) begin
                        sin_value <= submodule_result;
                        stage <= STAGE_CALCULATE_MULTIPLICATION;
                    end
                end
                STAGE_CALCULATE_MULTIPLICATION: begin
                    amplitude <= { i_product[72], i_product[70:35] };
                    stage <= STAGE_CALCULATE_SUM;
                end
                STAGE_CALCULATE_SUM: begin
                    result <= { i_sum[64], i_sum[35:0] };
                    o_ready <= 1'b1;
                    is_under_calculation <= 1'b0;
                end
            endcase
        end
        if (o_ready) begin
            o_ready <= 1'b0;
        end
    end

    wire [64:0] submodule_addend1;
    wire [64:0] submodule_addend2;
    wire [36:0] submodule_multiplier;
    wire [36:0] submodule_multiplicand;

    assign o_addend1 = i_data_ready | (stage == STAGE_PREPAGE_ALPHA) ? {44'd0, alpha} :
        stage == STAGE_CALCULATE_SIN_VALUE ? submodule_addend1 :
            {result[36], 28'd0, result[35:0]};
    assign o_addend2 = i_data_ready | (stage == STAGE_PREPAGE_ALPHA) ? {44'd0, omega} :
        stage == STAGE_CALCULATE_SIN_VALUE ? submodule_addend2 :
            {amplitude[36], 28'd0, amplitude[35:0]};

    assign o_multipler = stage != STAGE_CALCULATE_MULTIPLICATION ? submodule_multiplier : amplitude;
    // 此处依赖Sin模块保持住输出
    assign o_multiplicand = stage != STAGE_CALCULATE_MULTIPLICATION ? submodule_multiplicand : sin_value;

    Sin sin_instance (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_alpha_ready(should_start_submodule),
        .i_alpha_bits(alpha),  // TODO: 由于目前运行频率较低，总是假定乘法和加法的结果已经稳定。
        .o_ready(submodule_calculated),
        .o_bits(submodule_result),

        .o_multiplier(submodule_multiplier),
        .o_multiplicand(submodule_multiplicand),
        .i_product(i_product),

        .o_addend1(submodule_addend1),
        .o_addend2(submodule_addend2),
        .i_sum(i_sum)
    );
endmodule