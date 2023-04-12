
// 组装 + 信号选择。非流水线实现
module Serialized_Motion_Calculator (
    input i_sys_clock,
    input [15:0] i_unsigned_t,

    input i_is_3rd_degree_polynomial,
    input [36:0] i_3a3,
    input [36:0] i_3a3_plus_2a2,
    input [36:0] i_a1_plus_a2_plus_a3,
    input [36:0] i_pt,

    output [36:0] o_multipler,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [36:0] o_addend1,
    output [36:0] o_addend2,
    input [36:0] i_sum,

    output o_position_ready,
    output [36:0] o_position_bits
);
    localparam INVALID_MOTION_TYPE = 2'd0;
    localparam POLYNOMIAL_3RD_DEGREE = 2'd1;
    localparam SIMPLE_HARMONIC = 2'd2;

    reg [1:0] motion_type;
    reg is_under_calculation;

    reg [36:0] param1;
    reg [36:0] param2;
    reg [36:0] param3;
    reg [36:0] param4;

    wire [15:0] polynomial_3rd_degree_multipler;
    wire [36:0] polynomial_3rd_degree_multiplicand;
    wire polynomial_3rd_degree_done;
    wire [36:0] polynomial_3rd_degree_position;

    assign o_position_ready = motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_done : 1'b0;
    assign o_position_bits = polynomial_3rd_degree_position;

    assign o_multipler = motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_multipler : 0;
    assign o_multiplicand = motion_type == POLYNOMIAL_3RD_DEGREE ? polynomial_3rd_degree_multiplicand : 0;

    initial begin
        is_under_calculation <= 1'b0;
    end

    always @(posedge i_sys_clock) begin
        if (i_is_3rd_degree_polynomial) begin
            motion_type <= POLYNOMIAL_3RD_DEGREE;
        end else begin
            if (o_position_ready) begin
                motion_type <= INVALID_MOTION_TYPE;
            end
        end
    end
	
	wire [20:0] unused;

    // Pipelined_3rd_Degree_Polynomial_Calculator polynomial_3rd_degree_instance (
    //     .i_sys_clock(i_sys_clock),
    //     .i_data_ready(i_is_3rd_degree_polynomial),
    //     .i_unsigned_t(i_unsigned_t),
    //     .i_a3(i_3rd_degree_polynomial_a3),
    //     .i_a2(i_3rd_degree_polynomial_a2),
    //     .i_a1(i_3rd_degree_polynomial_a1),
    //     .i_a0(i_3rd_degree_polynomial_a0),
    //     .o_result_ready(polynomial_3rd_degree_done),
    //     .o_result(polynomial_3rd_degree_position),
    //
    //     .o_multipler({unused, polynomial_3rd_degree_multipler}),
    //     .o_multiplicand(polynomial_3rd_degree_multiplicand),
    //     .i_product({i_product[72], i_product[35:0]}),
    //
    //     .o_addend1(o_addend1),
    //     .o_addend2(o_addend2),
    //     .i_sum(i_sum)
    // );

    Pipelined_Differential_3rd_Degree_Polynomial_Calculator polynomial_3rd_degree_instance (
        .i_sys_clock(i_sys_clock),
        .i_data_ready(i_is_3rd_degree_polynomial),
        .i_unsigned_t(i_unsigned_t),
        .i_3a3(i_3a3),
        .i_3a3_plus_2a2(i_3a3_plus_2a2),
        .i_a1_plus_a2_plus_a3(i_a1_plus_a2_plus_a3),
        .i_pt(i_pt),
        .o_result_ready(polynomial_3rd_degree_done),
        .o_result_bits(polynomial_3rd_degree_position),

        .o_multipler({unused, polynomial_3rd_degree_multipler}),
        .o_multiplicand(polynomial_3rd_degree_multiplicand),
        .i_product({i_product[72], i_product[35:0]}),

        .o_addend1(o_addend1),
        .o_addend2(o_addend2),
        .i_sum(i_sum)
    );

endmodule