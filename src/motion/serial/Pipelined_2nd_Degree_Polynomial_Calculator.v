/**
 * 计算a₂t²+a₁t+a₀
 * 计算过程为(a₂t+a₁)t+a₀，输入后，2个时钟后o_result有效。
 */
module Pipelined_2nd_Degree_Polynomial_Calculator(
    input i_sys_clock,
    input i_data_ready,
    input [15:0] i_unsigned_t,
    input [36:0] i_a2,
    input [36:0] i_a1,
    input [36:0] i_a0,
    output reg o_result_ready,
    output [36:0] o_result_bits,

    output [15:0] o_multipler,
    output [36:0] o_multiplicand,
    input [36:0] i_product,

    output [36:0] o_addend1,
    output [36:0] o_addend2,
    input [36:0] i_sum
);
    reg [36:0] result;
    assign o_result_bits = result;

    reg is_under_calculation;
    localparam STAGE_A2xT = 0;
    localparam STAGE_A2T_PLUS_A1 = 1;
    localparam STAGE_A2TPA1xT = 2;
    localparam STAGE_FINAL_SUM = 3;
    reg [1:0] stage;

    assign o_multipler = i_unsigned_t;
    // 这里是条件选择而不是恒赋值为result可以少一个result <= i_a2的stage，同时保证信号的稳定
    assign o_multiplicand = is_under_calculation && stage != STAGE_A2xT ? result : i_a2;

    assign o_addend1 = result;
    // 这里如此判断同样是为了保证信号稳定
    assign o_addend2 = stage[1] ? i_a0 : i_a1;

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            is_under_calculation <= 1'b1;
            stage <= STAGE_A2xT;
        end
        if (is_under_calculation) begin
            stage <= stage + 1;
            case (stage)
                STAGE_A2xT: begin
                    result <= i_product;
                end
                STAGE_A2T_PLUS_A1: begin
                    result <= i_sum;
                end
                STAGE_A2TPA1xT: begin
                    result <= i_product;
                end
                STAGE_FINAL_SUM: begin
                    result <= i_sum;
                    o_result_ready <= 1'b1;
                    is_under_calculation <= 1'b0;
                end
            endcase
        end
        if (o_result_ready) begin
            o_result_ready <= 1'b0;
        end
    end
endmodule