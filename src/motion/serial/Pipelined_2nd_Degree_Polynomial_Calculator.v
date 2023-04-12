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
    input [36:0] i_sum,

    output d_is_under_calculation,
    output d_stage
);
    reg [15:0] t;
    reg [36:0] a0;

    reg [36:0] result;
    reg [36:0] addend;

    assign o_multipler = t;
    assign o_result_bits = result;
    assign o_multiplicand = result;
    assign o_addend1 = i_product;
    assign o_addend2 = addend;

    reg is_under_calculation;
    reg stage;

    assign d_is_under_calculation = is_under_calculation;
    assign d_stage = stage;

    initial begin
        is_under_calculation <= 1'b0;
        o_result_ready <= 1'b0;
    end

    always @(posedge i_sys_clock) begin
        if (i_data_ready) begin
            t <= i_unsigned_t;
            a0 <= i_a0;
            is_under_calculation <= 1'b1;
            // stage 0: prepare for a₂*t + a₁
            stage <= 1'b0;
            result <= i_a2;
            addend <= i_a1;
            o_result_ready <= 1'b0;
        end else begin
            if (is_under_calculation) begin
                stage <= ~stage;
                result <= i_sum;
                if (~stage) begin
                    addend <= a0;
                end else begin
                    o_result_ready <= 1'b1;
                    is_under_calculation <= 1'b0;
                end
            end else begin
                if (o_result_ready) begin
                    o_result_ready <= 1'b0;
                end
            end
        end
    end
endmodule