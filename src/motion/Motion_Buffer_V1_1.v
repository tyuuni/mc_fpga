`include "./config.vh"

module Motion_Buffer_V1_1 (
    input i_sys_clock,
    input i_reset,

    output o_empty,

    input i_indicator_ready,
    input [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] i_indicator_bits,
    input i_motion_ready,
    input [`MOTION_COMMAND_BIT_WIDTH - 1:0] i_motion_bits,

    input i_start,
    input i_stop,

    output o_next_motion_valid,
    output [1:0] o_next_motion,
    input i_read_next,

    output [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] o_current_indicator,
    output o_next_indicator_valid
);
    reg at_work;
    reg read_indicator;
    reg has_read_indicator;
    reg current_indicator_valid;
    reg next_indicator_valid;
    reg [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] current_indicator;
    reg [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] next_indicator;
    wire [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] current_indicator_minus_one = current_indicator - 1;

    assign o_next_indicator_valid = next_indicator_valid;
    assign o_current_indicator = current_indicator;

    reg read_motion;
    reg has_read_motion;
    reg current_motion_valid;
    reg next_motion_valid;
    reg [`MOTION_COMMAND_BIT_WIDTH - 1:0] current_motion;
    reg [`MOTION_COMMAND_BIT_WIDTH - 1:0] next_motion;

    assign o_next_motion_valid = current_motion_valid;
    assign o_next_motion = current_motion[`MOTION_COMMAND_BIT_WIDTH - 1:`MOTION_COMMAND_BIT_WIDTH - 2];

    wire [`MOTION_COMMAND_BIT_WIDTH - 1:0] read_motion_bits;
    wire [`MOTION_COMMAND_INDICATOR_BIT_WIDTH - 1:0] read_indicator_bits;

    localparam MOTION_NUMBER_PER_READ = `MOTION_COMMAND_BIT_WIDTH / 2;

    reg [3:0] motion_count;
    wire [3:0] motion_count_minus_one = motion_count - 1;

    always @(posedge i_sys_clock) begin
        if (read_indicator) begin
            read_indicator <= 0;
        end
        if (read_motion) begin
            read_motion <= 0;
        end
        has_read_indicator <= read_indicator;
        has_read_motion <= read_motion;
        if (i_reset || i_stop) begin
            at_work <= 0;
            current_indicator_valid <= 0;
            next_indicator_valid <= 0;
            current_motion_valid <= 0;
            next_motion_valid <= 0;
        end
        if (i_start) begin
            at_work <= 1;
            read_indicator <= !o_empty;
            read_motion <= !o_empty;
            current_indicator_valid <= 0;
            next_indicator_valid <= 0;
            current_motion_valid <= 0;
            next_motion_valid <= 0;
        end
        if (at_work) begin
            if (has_read_indicator) begin
                if (!current_indicator_valid) begin
                    current_indicator <= read_indicator_bits;
                    current_indicator_valid <= 1;
                end else begin
                    next_indicator <= read_indicator_bits;
                    next_indicator_valid <= 1;
                end
            end else begin
                if (!read_indicator && !next_indicator_valid) begin
                    read_indicator <= !o_empty;
                end
            end
            if (has_read_motion) begin
                if (!current_motion_valid) begin
                    current_motion <= read_motion_bits;
                    current_motion_valid <= 1;
                    motion_count <= MOTION_NUMBER_PER_READ;
                end else begin
                    next_motion <= read_motion_bits;
                    next_motion_valid <= 1;
                end
            end else begin
                if (!read_motion && !next_motion_valid) begin
                    if (current_indicator_valid) begin
                        read_motion <= 1;
                    end
                end
            end
        end
        if (i_read_next) begin
            if (motion_count_minus_one == 0) begin
                if (next_motion_valid) begin
                    current_motion <= next_motion;
                    motion_count <= MOTION_NUMBER_PER_READ;
                    next_motion_valid <= 0;
                end else begin
                    current_motion_valid <= 0;
                end
                if (current_indicator_minus_one == 0) begin
                    if (next_indicator_valid) begin
                        current_indicator <= next_indicator;
                        next_indicator_valid <= 0;
                    end else begin
                        current_indicator <= 0;
                        current_indicator_valid <= 0;
                    end
                end else begin
                    current_indicator <= current_indicator_minus_one;
                end
            end else begin
                current_motion <= { current_motion[`MOTION_COMMAND_BIT_WIDTH - 3:0], 2'd0 };
                motion_count <= motion_count_minus_one;
            end
        end
    end

    Motion_Buffer motion_buffer (
        .Reset(i_reset),
        .RPReset(i_reset),
        .WrClock(i_sys_clock),
        .WrEn(i_motion_ready),
        .Data(i_motion_bits),
        .RdClock(i_sys_clock),
        .RdEn(read_motion),
        .Q(read_motion_bits),
        .Empty(),
        .Full(),
        .AlmostEmpty(),
        .AlmostFull());

    Motion_Indicator motion_indicator (
        .Reset(i_reset),
        .RPReset(i_reset),
        .WrClock(i_sys_clock),
        .WrEn(i_indicator_ready),
        .Data(i_indicator_bits),
        .RdClock(i_sys_clock),
        .RdEn(read_indicator),
        .Q(read_indicator_bits),
        .Empty(o_empty),
        .Full(),
        .AlmostEmpty(),
        .AlmostFull());
endmodule