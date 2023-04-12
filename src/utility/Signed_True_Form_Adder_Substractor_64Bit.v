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

    wire [`VAlUE_BITS] o_a;
    wire [`VAlUE_BITS] o_b;
    wire should_add;

    Sign_Handler_64bit sign_handler (
        .i_is_adding(i_is_adding),
        .i_a(i_a),
        .i_b(i_b),
        .o_a(o_a),
        .o_b(o_b),
        .o_is_adding(should_add),
        .o_sign(o_result[`SIGN_BIT])
    );

    Adder_Substractor_Unsigned_64Bit adder_substractor (
        .Add_Sub(should_add),
        .DataA(o_a),
        .DataB(o_b),
        .Result(o_result[`VAlUE_BITS])
    );
endmodule


// TODO: modelsim不支持内置模块仿真，所以独立出handler来进行单元测试
module Sign_Handler_64bit(
    input i_is_adding,
    input [64:0] i_a,
    input [64:0] i_b,
    output [`VAlUE_BITS] o_a,
    output [`VAlUE_BITS] o_b,
    output o_is_adding,
    output o_sign
);

    wire a_b_having_opposite_signs = i_a[`SIGN_BIT] ^ i_b[`SIGN_BIT];
    wire should_substract = (i_is_adding & a_b_having_opposite_signs)
        | (~i_is_adding & ~a_b_having_opposite_signs);
    wire b_bigger_than_a = i_a[`VAlUE_BITS] < i_b[`VAlUE_BITS];
    wire should_switch_positions = should_substract & b_bigger_than_a;

    assign o_is_adding = ~should_substract;
    assign o_a = should_switch_positions ? i_b[`VAlUE_BITS] : i_a[`VAlUE_BITS];
    assign o_b = should_switch_positions ? i_a[`VAlUE_BITS] : i_b[`VAlUE_BITS];
    // 当结果的正负需要变成跟b一样时则改变a的符号，不如则选择a的符号
    assign o_sign = i_is_adding ? i_a[`SIGN_BIT] ^ (should_substract & b_bigger_than_a) :
    // TODO: 应该还有简化空间
        o_a == o_b ? i_b[`SIGN_BIT] :
            should_substract ? (i_b[`SIGN_BIT] ^ b_bigger_than_a) : i_a[`SIGN_BIT];

endmodule