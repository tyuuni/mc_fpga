
/**
 * TODO: 目前只是流水式计算，外部只需提供乘法器x1和加法器x1。完全的流水线需要外部提供乘法器x3和加法器x3。
 * 计算P(t)=a₃t³+a₂t²+a₁t+a₀
 * 差分下P(t+1)=P(t)+3a₃t²+(3a₃+2a₂)t+(a₃+a₂+a₁)
 * 流水线计算，每个时钟计算一次乘法或者加法，加法器及乘法器皆由外部提供。
 */
module Pipelined_Differential_3rd_Degree_Polynomial_Calculator(
    input i_sys_clock,
    input i_data_ready,
    input [19:0] i_unsigned_t,
    input [36:0] i_3a3,
    input [36:0] i_3a3_plus_2a2,
    input [36:0] i_a1_plus_a2_plus_a3,
    input [36:0] i_pt,
    output reg o_result_ready,
    output [36:0] o_result_bits,

    output [36:0] o_multipler,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [64:0] o_addend1,
    output [64:0] o_addend2,
    input [64:0] i_sum
);
    reg [64:0] result;
    assign o_result_bits = { result[64], result[35:0] };

    reg submodule_calculated;

    // 以下代码基本从Pipelined_2nd_Degree_Polynomial_Calculator拷贝，可以省去一个37位的寄存器存储结果
    reg is_submodule_under_calculation;
    localparam STAGE_A2xT = 0;
    localparam STAGE_A2T_PLUS_A1 = 1;
    localparam STAGE_A2TPA1xT = 2;
    localparam STAGE_FINAL_SUM = 3;
    reg [1:0] stage;

    assign o_multipler = { 17'd0, i_unsigned_t };
    assign o_multiplicand = is_submodule_under_calculation && stage != STAGE_A2xT ? result : i_3a3;

    assign o_addend1 = result;
    assign o_addend2 = is_submodule_under_calculation ?
        // 这里如此判断同样是为了保证信号稳定
        (stage[1] ? { i_a1_plus_a2_plus_a3[36], 28'd0, i_a1_plus_a2_plus_a3[35:0] }: { i_3a3_plus_2a2[36], 28'd0, i_3a3_plus_2a2[35:0]})
        : { i_pt[36], 28'd0, i_pt[35:0] };

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            is_submodule_under_calculation <= 1'b1;
            stage <= STAGE_A2xT;
        end
        if (is_submodule_under_calculation) begin
            stage <= stage + 1;
            case (stage)
                STAGE_A2xT: begin
                    result <= { i_product[72], i_product[63:0] };
                end
                STAGE_A2T_PLUS_A1: begin
                    result <= i_sum;
                end
                STAGE_A2TPA1xT: begin
                    result <= { i_product[72], i_product[63:0] };
                end
                STAGE_FINAL_SUM: begin
                    result <= i_sum;
                    submodule_calculated <= 1'b1;
                    is_submodule_under_calculation <= 1'b0;
                end
            endcase
        end
        o_result_ready <= submodule_calculated;
        if (submodule_calculated) begin
            submodule_calculated <= 1'b0;
            result <= i_sum;
        end
    end
endmodule