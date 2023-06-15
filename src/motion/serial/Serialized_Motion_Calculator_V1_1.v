
// 组装 + 信号选择。非流水线实现
module Serialized_Motion_Calculator_V1_1 (
    input i_sys_clock,

    input i_t_overflows,
    input [31:0] i_unsigned_t,

    input i_is_at_rest,
    input [31:0] i_resting_position_bits,

    input i_is_3rd_degree_polynomial,
    input [36:0] i_a3,
    input [36:0] i_a2,
    input [36:0] i_a1,
    input [36:0] i_a0,
    input [31:0] i_ending_position_3rd_degree_polynomial,

    input i_is_harmonic,
    input [36:0] i_amplitude_bits,
    input [21:0] i_omega_bits,
    input [17:0] i_phi0_bits,
    input [36:0] i_p0_bits,
    input [31:0] i_ending_position_harmonic,

    output [36:0] o_multipler,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum,

    output reg o_position_ready,
    output [36:0] o_position_bits
);
    localparam AT_REST = 0;
    localparam POLYNOMIAL_3RD_DEGREE = 1;
    localparam SIMPLE_HARMONIC = 2;

    reg [1:0] motion_type;
    reg is_under_calculation;

    wire [64:0] polynomial_3rd_degree_addend1;
    wire [64:0] polynomial_3rd_degree_addend2;
    wire [36:0] polynomial_3rd_degree_multipler;
    wire [36:0] polynomial_3rd_degree_multiplicand;
    wire polynomial_3rd_degree_done;
    wire [36:0] polynomial_3rd_degree_result_bits;

    wire [64:0] harmonic_addend1;
    wire [64:0] harmonic_addend2;
    wire [36:0] harmonic_multiplier;
    wire [36:0] harmonic_multiplicand;
    wire harmonic_done;
    wire [36:0] harmonic_result_bits;

    assign o_position_bits = !is_under_calculation ? 0 :
        motion_type == AT_REST ? { i_resting_position_bits[31], 5'd0, i_resting_position_bits[30:0] } :
            motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_result_bits : harmonic_result_bits ;

    assign o_addend1 = i_is_3rd_degree_polynomial || motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_addend1 : harmonic_addend1;
    assign o_addend2 = i_is_3rd_degree_polynomial || motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_addend2 : harmonic_addend2;
    assign o_multipler = i_is_3rd_degree_polynomial || motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_multipler : harmonic_multiplier;
    assign o_multiplicand = i_is_3rd_degree_polynomial || motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_multiplicand : harmonic_multiplicand;

    always @(posedge i_sys_clock) begin
        if (i_is_at_rest) begin
            is_under_calculation <= 1'b1;
            motion_type <= AT_REST;
            o_position_ready <= 1'b1;
        end
        if (i_is_3rd_degree_polynomial) begin
            is_under_calculation <= 1'b1;
            motion_type <= POLYNOMIAL_3RD_DEGREE;
        end
        if (i_is_harmonic) begin
            is_under_calculation <= 1'b1;
            motion_type <= SIMPLE_HARMONIC;
        end
        if (o_position_ready) begin
            is_under_calculation <= 1'b0;
            o_position_ready <= 1'b0;
        end else if (polynomial_3rd_degree_done || harmonic_done) begin
            o_position_ready <= 1'b1;
        end
    end

    Pipelined_3rd_Degree_Polynomial_Calculator polynomial_3rd_degree_instance (
        .i_sys_clock(i_sys_clock),
        .i_calculate(i_is_3rd_degree_polynomial),
        .i_t_overflows(i_t_overflows),
        .i_unsigned_t(i_unsigned_t),
        .i_a3(i_a3),
        .i_a2(i_a2),
        .i_a1(i_a1),
        .i_a0(i_a0),
        .i_output_when_t_overflows(i_ending_position_3rd_degree_polynomial),
        .o_result_ready(polynomial_3rd_degree_done),
        .o_result(polynomial_3rd_degree_result_bits),

        .o_multipler(polynomial_3rd_degree_multipler),
        .o_multiplicand(polynomial_3rd_degree_multiplicand),
        .i_product(i_product),

        .o_addend1(polynomial_3rd_degree_addend1),
        .o_addend2(polynomial_3rd_degree_addend2),
        .i_sum(i_sum)
    );

    Pipelined_Simple_Harmonic_Calculator_V1_1 harmonic_instance (
        .i_sys_clock(i_sys_clock),
        .i_calculate(i_is_harmonic),
        .i_t_overflows(i_t_overflows),
        .i_unsigned_t(i_unsigned_t),
        .i_amplitude_bits(i_amplitude_bits),
        .i_omega_bits(i_omega_bits),
        .i_phi0_bits(i_phi0_bits),
        .i_p0_bits(i_p0_bits),
        .i_output_when_t_overflows(i_ending_position_harmonic),

        .o_ready(harmonic_done),
        .o_bits(harmonic_result_bits),

        .o_multipler(harmonic_multiplier),
        .o_multiplicand(harmonic_multiplicand),
        .i_product(i_product),

        .o_addend1(harmonic_addend1),
        .o_addend2(harmonic_addend2),
        .i_sum(i_sum)
    );

endmodule