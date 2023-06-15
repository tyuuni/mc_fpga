`include "../../include/config.vh"

// 组装 + 信号选择。非流水线实现
module Serialized_Motion_Calculator_V1_1 (
    input i_sys_clock,

    input i_t_overflows,
    input [31:0] i_unsigned_t,
    input i_transform_coefficient_is_0,
    input i_transform_coefficient_is_1,
    input [35:0] i_transform_coefficient,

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

    output o_calculated,
    output [36:0] o_result
);
    reg [64:0] addend1;
    reg [64:0] addend2;
    wire [64:0] sum;

    Signed_True_Form_Adder_Substractor_64Bit adder_instance (
        .i_is_adding(1'b1),
        .i_a(addend1),
        .i_b(addend2),
        .o_result(sum)
    );

    reg [36:0] multiplier;
    reg [36:0] multiplicand;

    wire [72:0] product;

    Signed_True_Form_Multiplier_36x36 multiplier_instance (
        .i_mulplier(multiplier),
        .i_multiplicand(multiplicand),
        .o_product(product)
    );

    localparam AT_REST = 0;
    localparam POLYNOMIAL_3RD_DEGREE = 1;
    localparam SIMPLE_HARMONIC = 2;

    reg [1:0] motion_type;
    reg is_under_calculation;
    reg [2:0] stage;

    reg calculated;
    assign o_calculated = calculated;
    reg [36:0] result;
    assign o_result = result;

    always @(posedge i_sys_clock) begin
        if (calculated) begin
            calculated <= 0;
        end
        if (i_is_at_rest) begin
            is_under_calculation <= 1'b0;
            calculated <= 1'b1;
            motion_type <= AT_REST;
            if (i_transform_coefficient_is_0) begin
                result <= 0;
            end else begin
                result <= { i_unsigned_t[31], i_resting_position_bits[30:0], 5'd0 };
            end
        end
        if (i_is_3rd_degree_polynomial) begin
            if (i_transform_coefficient_is_0) begin
                is_under_calculation <= 1'b0;
                calculated <= 1'b1;
                result <= 0;
            end else begin
                is_under_calculation <= 1'b1;
                motion_type <= POLYNOMIAL_3RD_DEGREE;
                multiplier <= i_a3;
                multiplicand <= { 5'd0, i_unsigned_t };
            end
        end
        if (i_is_harmonic) begin
            is_under_calculation <= 1'b1;
            motion_type <= SIMPLE_HARMONIC;
        end
        if (is_under_calculation && motion_type == POLYNOMIAL_3RD_DEGREE) begin
            stage <= stage + 1;
            case (stage)
                0: begin
                    // stage 1: get a₃t and prepare for (a₃t+a₂)
                    addend1 <= { product[72], product[64:0] };
                    addend2 <= `EXPAND_36BITS_TO_64BITS(i_a2);
                end
                1: begin
                    // stage 2: get (a₃t+a₂) and prepare for (a₃t+a₂)t
                    multiplier <= { sum[64], sum[35:0] };
                end
                2: begin
                    // stage 3: get (a₃t+a₂)t and prepare for (a₃t+a₂)t + a₁
                    addend1 <= { product[72], product[64:0] };
                    addend2 <= `EXPAND_36BITS_TO_64BITS(i_a1);
                end
                3: begin
                    // stage 4: (a₃t+a₂)t + a₁ and prepare for ((a₃t+a₂)t + a₁)t
                    multiplier <= { sum[64], sum[35:0] };
                end
                4: begin
                    // stage 5: get ((a₃t+a₂)t + a₁)t and prepare for result
                    addend1 <= { product[72], product[64:0] };
                    addend2 <= `EXPAND_36BITS_TO_64BITS(i_a0);
                end
                5: begin
                    if (i_transform_coefficient_is_1) begin
                        result <= { sum[64], sum[35:0] };
                        calculated <= 1'b1;
                        is_under_calculation <= 1'b0;
                    end else begin
                        multiplier <= { 1'b0, i_transform_coefficient };
                        multiplicand <= { sum[64], sum[35:0] };
                    end
                end
                6: begin
                    result <= product[72:36];
                    calculated <= 1'b1;
                    is_under_calculation <= 1'b0;
                end
            endcase
        end
    end

endmodule