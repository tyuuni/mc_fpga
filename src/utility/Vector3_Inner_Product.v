/**
 * 计算R=[a, b, c][x, y, z]T。
 * 输入全依赖外部保持，计算完之前假定不会改变
*/
module Vector3_Inner_Product (
    input i_sys_clock,
    input i_start_calculation,
    input i_reset,
    input i_a_is_1,
    input [36:0] i_a_bits,
    input i_b_is_1,
    input [36:0] i_b_bits,
    input i_c_is_1,
    input [36:0] i_c_bits,
    input [36:0] i_x_bits,
    input [36:0] i_y_bits,
    input [36:0] i_z_bits,
    output reg o_result_ready,
    output [36:0] o_result_bits,
    output [32:0] o_result_32bits,

    output [36:0] o_multiplier,
    output [36:0] o_multiplicand,
    input [72:0] i_product,

    output [36:0] o_addend1,
    output [36:0] o_addend2,
    input [36:0] i_sum
);
    localparam STAGE_AxX = 0;
    localparam STAGE_BxY = 1;
    localparam STAGE_AX_PLUS_BY_AND_CxZ = 2;
    localparam STAGE_FINAL_SUM = 3;
    reg is_under_calculation;
    reg [1:0] stage;

    reg [36:0] addend1;
    reg [36:0] addend2;

    assign o_result_bits = addend1;
    assign o_result_32bits = { addend1[36], addend1[35:4] + 1 };

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_calculation <= 1'b0;
            o_result_ready <= 1'b0;
        end else if (i_start_calculation) begin
            is_under_calculation <= 1'b1;
            stage <= STAGE_AxX;
        end else if (is_under_calculation) begin
            stage <= stage + 1;
            case (stage)
                STAGE_AxX: begin
                    if (i_a_is_1) begin
                        addend1 <= i_x_bits;
                    end else begin
                        addend1 <= i_product[72:36];
                    end
                end
                STAGE_BxY: begin
                    if (i_b_is_1) begin
                        addend2 <= i_y_bits;
                    end else begin
                        addend2 <= i_product[72:36];
                    end
                end
                STAGE_AX_PLUS_BY_AND_CxZ: begin
                    addend1 <= i_sum;
                    if (i_c_is_1) begin
                        addend2 <= i_z_bits;
                    end else begin
                        addend2 <= i_product[72:36];
                    end
                end
                STAGE_FINAL_SUM: begin
                    addend1 <= i_sum;
                    is_under_calculation <= 1'b0;
                    o_result_ready <= 1'b1;
                end
            endcase
        end
        if (o_result_ready) begin
            o_result_ready <= 1'b0;
        end
    end

    assign o_addend1 = addend1;
    assign o_addend2 = addend2;

    assign o_multiplier = stage == STAGE_AxX ? i_a_bits :
        stage == STAGE_BxY ? i_b_bits : i_c_bits;
    assign o_multiplicand = stage == STAGE_AxX ? i_x_bits :
        stage == STAGE_BxY ? i_y_bits : i_z_bits;
endmodule