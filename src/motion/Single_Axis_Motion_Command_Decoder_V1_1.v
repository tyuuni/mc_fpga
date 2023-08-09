`include "./config.vh"

`define TYPE_BITS 191:184

module Single_Axis_Motion_Command_Decoder_V1_1 (
    input i_sys_clock,
    input i_instruction_ready,
    input [8 * (`MAX_MOTION_COMMAND_SIZE) - 1:0] i_instruction_bits,

    output o_is_at_rest,
    output [31:0] o_resting_position,

    output o_is_polynomial_3rd_degree,
    output [36:0] o_a3_polynomial_3rd_degree,
    output [36:0] o_a2_polynomial_3rd_degree,
    output [36:0] o_a1_polynomial_3rd_degree,
    output [36:0] o_a0_polynomial_3rd_degree,
    output [31:0] o_ending_position_polynomial_3rd_degree,

    output o_is_simple_harmonic,
    output [36:0] o_amplitude_simple_harmonic,
    output [21:0] o_omega_simple_harmonic,
    output [17:0] o_phi0_simple_harmonic,
    output [36:0] o_p0_simple_harmonic,
    output [31:0] o_ending_position_simple_harmonic
);

    reg is_valid_instruction;
    wire output_ready = is_valid_instruction;
    reg [8 * (`MAX_MOTION_COMMAND_SIZE) - 1:0] instruction_bits;

    assign o_is_at_rest = output_ready & (instruction_bits[`TYPE_BITS] == `AT_REST_MOTION_TYPE);
    assign o_resting_position = instruction_bits[183:152];

    assign o_is_polynomial_3rd_degree = output_ready & (instruction_bits[`TYPE_BITS] == `POLYNOMIAL_3RD_DEGREE_MOTION_TYPE);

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
    assign o_ending_position_polynomial_3rd_degree = instruction_bits[183:152];

    assign o_is_simple_harmonic = output_ready & (instruction_bits[`TYPE_BITS] == `SIMPLE_HARMONIC_MOTION_TYPE);

    assign o_amplitude_simple_harmonic[36] = instruction_bits[147];
    assign o_p0_simple_harmonic[36] = instruction_bits[144];

    assign o_amplitude_simple_harmonic[35:4] = instruction_bits[143:112];
    assign o_omega_simple_harmonic[15:0] = instruction_bits[111:96];
    assign o_phi0_simple_harmonic[15:0] = instruction_bits[95:80];
    assign o_p0_simple_harmonic[35:4] = instruction_bits[79:48];
    assign o_amplitude_simple_harmonic[3:0] = instruction_bits[47:44];
    assign o_p0_simple_harmonic[3:0] = instruction_bits[43:40];
    assign o_omega_simple_harmonic[21:16] = instruction_bits[39:34];
    assign o_phi0_simple_harmonic[17:16] = instruction_bits[33:32];
    assign o_ending_position_simple_harmonic = instruction_bits[183:152];

    always @(posedge i_sys_clock) begin
        is_valid_instruction <= i_instruction_ready;
        if (i_instruction_ready) begin
            instruction_bits <= i_instruction_bits;
        end
    end


endmodule