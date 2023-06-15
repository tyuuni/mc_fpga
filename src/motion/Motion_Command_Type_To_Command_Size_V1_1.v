
`include "./config.vh"

module Motion_Command_Type_To_Command_Size_V1_1 (
    input i_sys_clock,
    input [7:0] i_motion_type,
    output [$clog2(`MAX_MOTION_COMMAND_SIZE):0] o_size
);
    reg [$clog2(`CROSS_AXIS_COMMAND_SIZE_IN_BYTES):0] size;
    assign o_size = size;

    always @(posedge i_sys_clock) begin
        case (i_motion_type)
            `POLYNOMIAL_3RD_DEGREE_MOTION_TYPE: begin
                size <= `POLYNOMIAL_3RD_DEGREE_MOTION_COMMAND_SIZE;
            end
            `SIMPLE_HARMONIC_MOTION_TYPE: begin
                size <= `SIMPLE_HARMONIC_MOTION_COMMAND_SIZE;
            end
            default : begin
                size <= `AT_REST_MOTION_COMMAND_SIZE;
            end
        endcase
    end

endmodule