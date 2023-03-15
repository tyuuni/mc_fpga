
module Motion_Command_Carrier(
    input i_sys_clock,
    input i_instruction_ready,
    input [7:0] i_instruction_bits,

    output o_cross_axis_selected,
    output [23:0] o_cross_axis_command_bits,

    output [2:0] o_selected_axis_no,
    output [127:0] o_single_axis_command_bits,

    output d_is_valid,
    output [1:0] d_state,
    output [4:0] d_buffered_count,
    output [2:0] d_selected_axis_no,
    output d_single_axis_data_ready,
    output d_cross_axis_selected
);

    localparam CROSS_AXIS_COMMAND_SIZE_MINUS_1_IN_BYTE = 2'b10;
    localparam SINGLE_AXIS_COMMAND_SIZE_MINUS_1_IN_BYTES = 5'd17;
    localparam UNSELETED_AXIS = 3'd0;

    localparam IDLE_STATE = 2'b00;
    localparam BUFFERING_CROSS_COMMAND_STATE = 2'b01;
    localparam AWAITING_SINGLE_AXIS_BUFFERING_STATE = 2'b10;
    localparam BUFFERING_SINGLE_AXIS_STATE = 2'b11;

    reg is_valid;
    reg [7:0] instruction_bits;

    assign d_is_valid = is_valid;
    assign o_instruction_bits = instruction_bits;

    reg [1:0] state;
    reg [4:0] buffered_count;
    reg single_axis_data_ready;
    reg [2:0] selected_axis_no;
    reg cross_axis_selected;

    assign d_state = state;
    assign d_buffered_count = buffered_count;
    assign d_selected_axis_no = selected_axis_no;
    assign d_cross_axis_selected = cross_axis_selected;
    assign d_single_axis_data_ready = single_axis_data_ready;

    initial begin
        is_valid = 1'b0;
        instruction_bits = 8'h0;
        state = IDLE_STATE;
        buffered_count = 5'd0;
        cross_axis_selected <= 1'b0;
        selected_axis_no <= UNSELETED_AXIS;
        single_axis_data_ready <= 1'b0;
    end

    always @(posedge i_sys_clock) begin
        is_valid <= i_instruction_ready;
        instruction_bits <= i_instruction_bits;
    end

    always @(posedge i_sys_clock) begin
        case (state)
            IDLE_STATE: begin
                if (i_instruction_ready && i_instruction_bits == 8'h81) begin
                    state <= BUFFERING_CROSS_COMMAND_STATE;
                    buffered_count <= 5'd0;
                    cross_axis_selected <= 1'b0;
                end
            end
            BUFFERING_CROSS_COMMAND_STATE: begin
                if (i_instruction_ready) begin
                    cross_axis_selected <= 1'b1;
                    buffered_count <= buffered_count + 1;
                    if (buffered_count[1:0] == CROSS_AXIS_COMMAND_SIZE_MINUS_1_IN_BYTE) begin
                        state <= AWAITING_SINGLE_AXIS_BUFFERING_STATE;
                    end
                end else begin
                    cross_axis_selected <= 1'b0;
                end
            end
            AWAITING_SINGLE_AXIS_BUFFERING_STATE: begin
                cross_axis_selected <= 1'b0;
                if (i_instruction_ready) begin
                    if (i_instruction_bits == 8'h83) begin
                        state <= BUFFERING_SINGLE_AXIS_STATE;
                        buffered_count <= 5'd0;
                    end else if (i_instruction_bits == 8'h82) begin
                        state <= IDLE_STATE;
                    end
                end
            end
            BUFFERING_SINGLE_AXIS_STATE: begin
                if (i_instruction_ready) begin
                    buffered_count <= buffered_count + 1;
                    if (buffered_count == 5'h0) begin
                        selected_axis_no <= i_instruction_bits[2:0];
                    end else begin
                        if (buffered_count == SINGLE_AXIS_COMMAND_SIZE_MINUS_1_IN_BYTES) begin
                            state <= AWAITING_SINGLE_AXIS_BUFFERING_STATE;
                            single_axis_data_ready <= 1'b0;
                        end else begin
                            single_axis_data_ready <= 1'b1;
                        end
                    end
                end else begin
                    single_axis_data_ready <= 1'b0;
                end
            end
        endcase
    end

    // TODO: 以后实在不行还可以优化这部分, 共用一个Bits_Connector_8_To_128
    Bits_Connector_8_To_24 cross_axis_command_connector(
        .i_sys_clock(i_sys_clock),
        .i_data_ready(cross_axis_selected),
        .i_data_bits(instruction_bits),
        .o_data_ready(o_cross_axis_selected),
        .o_data_bits(o_cross_axis_command_bits)
    );

    wire single_axis_data_connected;

    assign o_selected_axis_no = single_axis_data_connected ? selected_axis_no : UNSELETED_AXIS;

    Bits_Connector_8_To_128 single_axis_command_connector(
        .i_sys_clock(i_sys_clock),
        .i_data_ready(single_axis_data_ready),
        .i_data_bits(instruction_bits),
        .o_data_ready(single_axis_data_connected),
        .o_data_bits(o_single_axis_command_bits)
    );
endmodule
