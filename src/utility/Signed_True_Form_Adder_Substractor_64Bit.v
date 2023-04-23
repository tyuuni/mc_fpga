// deprecated

`define SIGN_BIT 64
`define VAlUE_BITS 63:0
/**
 * 注意o_result是0的情况下会存在+0,-0两种表示。
 * 这个缺陷在运动控制里反而是优势，可以减少位置在原点时运动方向的电平变化，模块保证如下性质：
 * 使用加法时，结果与i_a同号，使用减法时，结果与i_b同号，即x > 0时，
 * a. -x + x = -0
 * b. x + (-x) = 0
 * c. x - x = 0
 * d. (-x) - (-x) = -0
 * 另外
 * e. 0 + (±0) = 0
 * f. -0 + (±0) = -0
 * g. 0 - (±0) = ±0
 * h. -0 - (±0) = ±0
*/

module Signed_True_Form_Adder_Substractor_64Bit (
    input i_is_adding,
    input [64:0] i_a,
    input [64:0] i_b,
    output [64:0] o_result
);
    wire a_b_having_opposite_signs = i_a[`SIGN_BIT] ^ i_b[`SIGN_BIT];
    wire should_substract = (i_is_adding & a_b_having_opposite_signs)
        | (~i_is_adding & ~a_b_having_opposite_signs);
    wire b_bigger_than_a_63_48 = i_a[63:48] < i_b[63:48];
    wire b_equaling_a_63_48 = i_a[63:48] == i_b[63:48];
    wire b_bigger_than_a_47_32 = i_a[47:32] < i_b[47:32];
    wire b_equaling_a_47_32 = i_a[47:32] == i_b[47:32];
    wire b_bigger_than_a_31_16 = i_a[31:16] < i_b[31:16];
    wire b_equaling_a_31_16 = i_a[31:16] == i_b[31:16];
    wire b_bigger_than_a_15_0 = i_a[15:0] < i_b[15:0];
    wire b_bigger_than_a_31_0 = b_bigger_than_a_31_16 | (b_equaling_a_31_16 & b_bigger_than_a_15_0);
    wire b_bigger_than_a_47_0 = b_bigger_than_a_47_32 | (b_equaling_a_47_32 & b_bigger_than_a_31_0);
    wire b_bigger_than_a = b_bigger_than_a_63_48 | (b_equaling_a_63_48 & b_bigger_than_a_47_0);
    wire should_switch_positions = should_substract & b_bigger_than_a;

    wire is_adding = ~should_substract;
    // 当结果的正负需要变成跟b一样时则改变a的符号，不如则选择a的符号
    assign o_result[64] = i_is_adding ? i_a[`SIGN_BIT] ^ (should_substract & b_bigger_than_a) :
        // TODO: 应该还有简化空间
        i_a[63:0] == i_b[63:0] ? i_b[`SIGN_BIT] :
            should_substract ? (i_b[`SIGN_BIT] ^ b_bigger_than_a) : i_a[`SIGN_BIT];

    wire [63:0] a_plus_b = i_a + i_b;
    wire [63:0] a_minus_b = i_a - i_b;
    wire [63:0] b_minus_a = i_b - i_a;

    assign o_result[63:0] = is_adding ? a_plus_b : should_switch_positions ? b_minus_a : a_minus_b;
endmodule