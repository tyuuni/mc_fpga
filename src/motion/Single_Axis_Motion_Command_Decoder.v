// TODO: use unified macro definition
`define COMMAND_SIZE_IN_BYTES 20

`define TYPE_BITS 159:152
`define IO_CONTROL_BITS 151:144


module Single_Axis_Motion_Command_Decoder (
    input i_sys_clock,
    input i_instruction_ready,
    input [8 * (`COMMAND_SIZE_IN_BYTES) - 1:0] i_instruction_bits,

    output o_is_at_rest,
    output [36:0] o_resting_position,

    output o_is_polynomial_3rd_degree,
    output [36:0] o_a3_polynomial_3rd_degree,
    output [36:0] o_a2_polynomial_3rd_degree,
    output [36:0] o_a1_polynomial_3rd_degree,
    output [36:0] o_a0_polynomial_3rd_degree,

    output o_is_simple_harmonic,
    output [36:0] o_amplitude_simple_harmonic,
    output [19:0] o_omega_simple_harmonic,
    output [19:0] o_phi0_simple_harmonic,
    output [36:0] o_p0_simple_harmonic
);
    localparam AT_REST_MOTION_TYPE = 8'd0;
    localparam POLYNOMIAL_3RD_DEGREE_MOTION_TYPE = 8'd1;
    localparam SIMPLE_HARMONIC_MOTION_TYPE = 8'd2;

    reg is_valid_instruction;
    reg delayed_is_valid_instruction;
    wire output_ready = ~is_valid_instruction & delayed_is_valid_instruction;
    reg [8 * (`COMMAND_SIZE_IN_BYTES) - 1:0] instruction_bits;

    assign o_is_at_rest = output_ready & (instruction_bits[`TYPE_BITS] == AT_REST_MOTION_TYPE);
    assign o_resting_position[36] = instruction_bits[144];
    assign o_resting_position[35:0] = instruction_bits[143:108];

    assign o_is_polynomial_3rd_degree = output_ready & (instruction_bits[`TYPE_BITS] == POLYNOMIAL_3RD_DEGREE_MOTION_TYPE);

    assign o_a3_polynomial_3rd_degree[36] = instruction_bits[147];
    assign o_a2_polynomial_3rd_degree[36] = instruction_bits[146];
    assign o_a1_polynomial_3rd_degree[36] = instruction_bits[145];
    assign o_a0_polynomial_3rd_degree[36] = instruction_bits[144];

    assign o_a3_polynomial_3rd_degree[35:4] = instruction_bits[143:112];
    assign o_a2_polynomial_3rd_degree[35:4] = instruction_bits[111:80];
    assign o_a1_polynomial_3rd_degree[35:4] = instruction_bits[79:48];
    assign o_a0_polynomial_3rd_degree[35:4] = instruction_bits[47:16];

    assign o_a3_polynomial_3rd_degree[3:0] = instruction_bits[15:12];
    assign o_a2_polynomial_3rd_degree[3:0] = instruction_bits[11:8];
    assign o_a1_polynomial_3rd_degree[3:0] = instruction_bits[7:4];
    assign o_a0_polynomial_3rd_degree[3:0] = instruction_bits[3:0];

    assign o_is_simple_harmonic = output_ready & (instruction_bits[`TYPE_BITS] == SIMPLE_HARMONIC_MOTION_TYPE);

    assign o_amplitude_simple_harmonic[36] = instruction_bits[147];
    assign o_p0_simple_harmonic[36] = instruction_bits[144];

    assign o_amplitude_simple_harmonic[35:4] = instruction_bits[143:112];
    assign o_omega_simple_harmonic[19:0] = instruction_bits[99:80];
    assign o_phi0_simple_harmonic[19:0] = instruction_bits[67:48];
    assign o_p0_simple_harmonic[35:4] = instruction_bits[47:16];

    assign o_amplitude_simple_harmonic[3:0] = instruction_bits[3:0];
    assign o_p0_simple_harmonic[3:0] = instruction_bits[3:0];

    initial begin
        is_valid_instruction <= 1'b0;
    end

    always @(posedge i_sys_clock) begin
        is_valid_instruction <= i_instruction_ready;
        delayed_is_valid_instruction <= is_valid_instruction;
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
    end


endmodule