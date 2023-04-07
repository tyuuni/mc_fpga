/**
 * TODO: 目前只是流水式计算，完全流水线实现需要额外资源。
 * 计算Asin(ωt+φ₀)+P₀ 其中ωt+φ₀=ϑ∈[0, 2¹⁰)存在单位换算rad(ϑ)=(π/4)/2¹⁰
 * ip核最大支持的sine table: (ϑ: 10bit) → 32bit
 *
 */
module Pipelined_Simple_Harmonic_Calculator (
    input i_sys_clock,
    input [15:0] i_unsigned_t,
    input [23:0] i_amplitude,
    input [23:0] i_angular_speed,
    input [23:0] i_initial_phase,
    input [35:0] i_initial_position,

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
    // reg [15:0] t;
    // reg [35:0] a1;
    // reg [35:0] a0;
    //
    // reg [35:0] result;
    // reg [35:0] addend;
    //
    // assign o_multipler = t;
    // assign o_result = result;
    // assign o_multiplicand = result;
    // assign o_addend1 = result;
    // assign o_addend2 = addend;
    //
    // reg is_under_calculation;
    // reg [1:0] stage;
    //
    // assign d_is_under_calculation = is_under_calculation;
    // assign d_stage = stage;
    //
    // initial begin
    //     is_under_calculation <= 1'b0;
    //     o_result_ready <= 1'b0;
    // end
    //
    // always @(posedge i_sys_clock) begin
    //     if (i_data_ready) begin
    //         t <= i_unsigned_t;
    //         a1 <= i_a1;
    //         a0 <= i_a0;
    //         is_under_calculation <= 1'b1;
    //         // stage 0: prepare for a₃*t + a₂
    //         stage <= 2'd0;
    //         result <= i_a3;
    //         addend <= i_a2;
    //         o_result_ready <= 1'b0;
    //     end else begin
    //         if (is_under_calculation) begin
    //             stage <= stage + 1;
    //             case (stage)
    //                 2'd0: begin
    //                     // stage 1: get (a₃t+a₂) and prepare for (a₃t+a₂)t + a₁
    //                     result <= i_sum;
    //                     addend <= a1;
    //                 end
    //                 2'd1: begin
    //                     // stage 2: get ((a₃t+a₂)t + a₁) and prepare for result
    //                     result <= i_sum;
    //                     addend <= a0;
    //                 end
    //                 2'd2: begin
    //                     o_result_ready <= 1'b1;
    //                     result <= i_sum;
    //                     is_under_calculation <= 1'b0;
    //                 end
    //             endcase
    //         end else begin
    //             if (o_result_ready) begin
    //                 o_result_ready <= 1'b0;
    //             end
    //         end
    //     end
    // end
endmodule