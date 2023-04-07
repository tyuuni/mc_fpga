
/**
 * 注意o_result是0的情况下会存在+0,-0两种表示。
 * 这个缺陷在运动控制里反而是优势，可以减少位置在原点时运动方向的电平变化，模块保证如下性质：
 * -- 以下x >= 0
 * a. -x + x = -0
 * b. -x - (-x) = -0
 * c. x - x = 0
 * d. x + (-x) = 0
*/

module Signed_True_Form_Multiplier_36x36(
    input [35:0] i_mulplier,
    input [35:0] i_multiplicand,
    output [71:0] o_product
);
    assign o_product[71] = i_mulplier[35] ^ i_multiplicand[35];

    Multiplier_Unsigned_36x36 multiplier (
        .DataA(i_mulplier[34:0]),
        .DataB(i_multiplicand[34:0]),
        .Result(o_product[70:0])
    );
endmodule
