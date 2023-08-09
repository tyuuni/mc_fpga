`include "../../include/config.vh"
/**
 * TODO: 目前只是流水式计算，外部只需提供乘法器x1和加法器x1。完全的流水线需要外部提供乘法器x3和加法器x3。
 * 计算a₃t³+a₂t²+a₁t+a₀，其中t是16位非负整数，系数全为36定点小数(原码，首位符号位，末4位为小数)，输入保证计算结果仍在36位表示范围之内。
 * 流水线计算，每个时钟计算一次乘法或者加法，加法器及乘法器皆由外部提供。
 * 计算过程为((a₃t+a₂)t+a₁)t+a₀，输入后，3个时钟后o_result有效。
 *
 * 另外要注意的就是计算过程中的数据范围超限问题：
 * 首先有-2³⁶ < a₃t³+a₂t²+a₁t+a₀ < 2³⁶, -2³⁶ < aᵢ < 2³⁶, 0 < t < 2¹⁶ (t=0时没有超界问题)
 * ⇒ -2³⁷=-2³⁶-2³⁶ < ((a₃t+a₂)t+a₁)t < 2³⁶+2³⁶=2³⁷
 * ⇒ -2³⁷ < (a₃t+a₂)t+a₁ < 2³⁷
 * ⇒ -2³⁷-2³⁶ < (a₃t+a₂)t < 2³⁷+2³⁶
 * ⇒ -2³⁸=-2³⁷-2³⁶-2³⁶ < a₃t < 2³⁷+2³⁶+2³⁶=2³⁸
 * 理论上不算符号位38位的加法器足够，乘法结果也只要取38位。
 * !important! 但是由于ip核乘法器做多只支持36位输入，所以arm端需要确保每一步的计算结果都落在(-2³⁶, 2³⁶)。
 */
module Pipelined_3rd_Degree_Polynomial_Calculator(
    input i_sys_clock,

    input i_calculate,
    input i_t_overflows,
    input [31:0] i_unsigned_t,
    input [36:0] i_a3,
    input [36:0] i_a2,
    input [36:0] i_a1,
    input [36:0] i_a0,
    input [31:0] i_output_when_t_overflows,
    output reg o_result_ready,
    output [36:0] o_result,

    output [36:0] o_multipler,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum
);
    reg [64:0] result;
    assign o_result = { result[64], result[35:0] };

    assign o_multipler = { 4'd0, i_unsigned_t };
    assign o_multiplicand = { result[64], result[35:0] };

    reg [64:0] addend;
    assign o_addend1 = addend;
    assign o_addend2 = result;

    reg is_under_calculation;
    reg [2:0] stage;

    always @(posedge i_sys_clock) begin
        if (o_result_ready) begin
            o_result_ready <= 0;
        end
        if (i_calculate) begin
            if (i_t_overflows) begin
                o_result_ready <= 1;
                result <= { i_output_when_t_overflows[31], 33'd0, i_output_when_t_overflows[30:0] };
            end else begin
                is_under_calculation <= 1'b1;
                // stage 0: prepare for a₃*t + a₂
                stage <= 0;
                result <= `EXPAND_36BITS_TO_64BITS(i_a3);
            end
        end
        if (is_under_calculation) begin
            stage <= stage + 1;
            case (stage)
                0: begin
                    // stage 1: get a₃t and prepare for (a₃t+a₂)
                    result <= { i_product[72], i_product[64:0] };
                    addend <= `EXPAND_36BITS_TO_64BITS(i_a2);
                end
                1: begin
                    // stage 2: get (a₃t+a₂) and prepare for (a₃t+a₂)t
                    result <= i_sum;
                end
                2: begin
                    // stage 3: get (a₃t+a₂)t and prepare for (a₃t+a₂)t + a₁
                    result <= { i_product[72], i_product[64:0] };
                    addend <= `EXPAND_36BITS_TO_64BITS(i_a1);
                end
                3: begin
                    // stage 4: (a₃t+a₂)t + a₁ and prepare for ((a₃t+a₂)t + a₁)t
                    result <= i_sum;
                end
                4: begin
                    // stage 5: get ((a₃t+a₂)t + a₁)t and prepare for result
                    result <= { i_product[72], i_product[64:0] };
                    addend <= `EXPAND_36BITS_TO_64BITS(i_a0);
                end
                5: begin
                    result <= i_sum;
                    o_result_ready <= 1'b1;
                    is_under_calculation <= 1'b0;
                end
            endcase
        end
    end
endmodule