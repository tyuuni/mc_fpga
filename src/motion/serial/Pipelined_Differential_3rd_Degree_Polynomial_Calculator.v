
/**
 * TODO: 目前只是流水式计算，外部只需提供乘法器x1和加法器x1。完全的流水线需要外部提供乘法器x3和加法器x3。
 * 计算P(t)=a₃t³+a₂t²+a₁t+a₀
 * 差分下P(t+1)=P(t)+3a₃t²+(3a₃+2a₂)t+(a₃+a₂+a₁)
 * 流水线计算，每个时钟计算一次乘法或者加法，加法器及乘法器皆由外部提供。
 */
module Pipelined_Differential_3rd_Degree_Polynomial_Calculator(
    input i_sys_clock,
    input i_data_ready,
    input [15:0] i_unsigned_t,
    input [36:0] i_3a3,
    input [36:0] i_3a3_plus_2a2,
    input [36:0] i_a1_plus_a2_plus_a3,
    input [36:0] i_pt,
    output reg o_result_ready,
    output [36:0] o_result_bits,

    output [15:0] o_multipler,
    output [36:0] o_multiplicand,
    input [36:0] i_product,

    output [36:0] o_addend1,
    output [36:0] o_addend2,
    input [36:0] i_sum
);
    assign o_result_bits = i_sum;

    reg [36:0] pt;

    reg is_submodule_under_calculation;

    initial begin
        is_submodule_under_calculation <= 1'b0;
        o_result_ready <= 1'b0;
    end

    wire submodule_calculated;

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            is_submodule_under_calculation <= 1'b1;
            o_result_ready <= 1'b0;
            pt <= i_pt;
        end else if (submodule_calculated) begin
            is_submodule_under_calculation <= 1'b0;
            o_result_ready <= 1'b1;
        end else if (o_result_ready) begin
            o_result_ready <= 1'b0;
        end
    end

    wire [36:0] submodule_result;
    wire [36:0] submodule_addend1;
    wire [36:0] submodule_addend2;

    assign o_addend1 = is_submodule_under_calculation & ~submodule_calculated ? submodule_addend1 : pt;
    // 这里依赖Pipelined_2nd_Degree_Polynomial_Calculator保持住o_result_bits
    assign o_addend2 = is_submodule_under_calculation & ~submodule_calculated ? submodule_addend2 : submodule_result;

    Pipelined_2nd_Degree_Polynomial_Calculator calculator (
        .i_sys_clock(i_sys_clock),
        .i_data_ready(i_data_ready),
        .i_unsigned_t(i_unsigned_t),
        .i_a2(i_3a3),
        .i_a1(i_3a3_plus_2a2),
        .i_a0(i_a1_plus_a2_plus_a3),
        .o_result_ready(submodule_calculated),
        .o_result_bits(submodule_result),

        .o_multipler(o_multipler),
        .o_multiplicand(o_multiplicand),
        .i_product(i_product),

        .o_addend1(submodule_addend1),
        .o_addend2(submodule_addend2),
        .i_sum(i_sum)
    );
endmodule