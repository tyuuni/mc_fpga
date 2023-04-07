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
    input i_data_ready,
    input [15:0] i_unsigned_t,
    input [35:0] i_a3,
    input [35:0] i_a2,
    input [35:0] i_a1,
    input [35:0] i_a0,
    output reg o_result_ready,
    output [35:0] o_result,

    output [15:0] o_multipler,
    output [35:0] o_multiplicand,
    input [35:0] i_product,

    output [35:0] o_addend1,
    output [35:0] o_addend2,
    input [35:0] i_sum,

    output d_is_under_calculation,
    output [2:0] d_stage
);
    reg [15:0] t;
    reg [35:0] a1;
    reg [35:0] a0;

    reg [35:0] result;
    reg [35:0] addend;

    assign o_multipler = t;
    assign o_result = result;
    assign o_multiplicand = result;
    assign o_addend1 = i_product;
    assign o_addend2 = addend;

    reg is_under_calculation;
    reg [1:0] stage;

    assign d_is_under_calculation = is_under_calculation;
    assign d_stage = stage;

    initial begin
        is_under_calculation <= 1'b0;
        o_result_ready <= 1'b0;
    end

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            t <= i_unsigned_t;
            a1 <= i_a1;
            a0 <= i_a0;
            is_under_calculation <= 1'b1;
            // stage 0: prepare for a₃*t + a₂
            stage <= 2'd0;
            result <= i_a3;
            addend <= i_a2;
            o_result_ready <= 1'b0;
        end else begin
            if (is_under_calculation) begin
                stage <= stage + 1;
                case (stage)
                    2'd0: begin
                        // stage 1: get (a₃t+a₂) and prepare for (a₃t+a₂)t + a₁
                        result <= i_sum;
                        addend <= a1;
                    end
                    2'd1: begin
                        // stage 2: get ((a₃t+a₂)t + a₁) and prepare for result
                        result <= i_sum;
                        addend <= a0;
                    end
                    2'd2: begin
                        o_result_ready <= 1'b1;
                        result <= i_sum;
                        is_under_calculation <= 1'b0;
                    end
                endcase
            end else begin
                if (o_result_ready) begin
                    o_result_ready <= 1'b0;
                end
            end
        end
    end
endmodule