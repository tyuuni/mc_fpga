


module Signed_True_Form_Subtractor_N_Bits_Keeping_Sign_Of_B #(
    parameter N = 8
)(
    input [N - 1: 0] i_a,
    input [N - 1: 0] i_b,
    output [N - 1: 0] o_diff
);
    localparam SIGN_BIT = N - 1;
    localparam VALUE_BITS = SIGN_BIT - 1;
    wire a_b_having_opposite_signs = i_a[SIGN_BIT] ^ i_b[SIGN_BIT];
    wire b_bigger_than_a = i_b[VALUE_BITS:0] > i_a[VALUE_BITS:0];

    wire [VALUE_BITS:0] sub_a = ~a_b_having_opposite_signs & b_bigger_than_a ? i_b[VALUE_BITS:0] : i_a[VALUE_BITS:0];
    wire [VALUE_BITS:0] sub_b = ~a_b_having_opposite_signs & b_bigger_than_a ? i_a[VALUE_BITS:0] : i_b[VALUE_BITS:0];

    assign o_diff[SIGN_BIT] = i_a[VALUE_BITS:0] == i_b[VALUE_BITS:0] ? i_b[SIGN_BIT]
        : (a_b_having_opposite_signs ? i_a[SIGN_BIT]
        // i_b > i_a则变号
        : (i_b[SIGN_BIT] ^ b_bigger_than_a));

    // 可以用两个减法器再选择结果来进一步优化电路速度，目前没有必要
    assign o_diff[VALUE_BITS:0] = a_b_having_opposite_signs ? (i_a[VALUE_BITS:0] + i_b[VALUE_BITS:0]) : (sub_a - sub_b);

endmodule
