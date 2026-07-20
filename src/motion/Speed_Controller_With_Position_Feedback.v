`include "../include/config.vh"

`define T_TYPE_INITIAL_SAMPLING_TIME 0
`define T_TYPE_TRACING_START_TIME 0
`define T_TYPE_TRACING_END_TIME 1
`define T_TYPE_FEEDBACK_INTERVAL 2
`define T_TYPE_DELAY_OF_STEPPER_MOVE_AFTER_RECIEVING_PULSE 3

module Speed_Controller_With_Position_Feedback (
    input i_sys_clock,

    input i_save_speed,
    input [8:0] i_speed_level,
    input [17:0] i_reciprocal_of_speed,

    input i_set_t,
    input [1:0] i_set_t_type,
    input [31:0] i_set_t_bits,

    input [31:0] i_time,

    input i_reset,

    input i_start_motion,
    input i_limit_triggered,
    input i_force_stop,
    input i_switch_to_next,

    output o_halted,

    input [`TRACING_AXIS_POSITION_FEEDBACK_WIDTH] i_position_feedback,

    output [19:0] o_next_t,
    output o_next_emit_pulse,
    output o_next_reverse_direction
);
    reg  [ 8:0] next_speed_level;
    wire [17:0] next_interval;

    Pulse_Intervals_V1_1 pulse_intervals (
        .WrClock(i_sys_clock),
        .WrClockEn(1'b1),
        .WE(i_save_speed),
        .WrAddress(i_speed_level),
        .Data(i_reciprocal_of_speed),
        .RdClock(i_sys_clock),
        .RdAddress(next_speed_level),
        .RdClockEn(1'b1),
        .Reset(1'b0),
        .Q(next_interval)
    );

    wire initial_sampling;
    wire start_tracing;
    wire stopped;

    Position_Feedback_Tracing_Director director (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_set_t(i_set_t),
        .i_set_t_type(i_set_t_type),
        .i_set_t_bits(i_set_t_bits),

        .i_time(i_time),

        .i_start_motion(i_start_motion),
        .i_force_stop(i_force_stop),
        .i_stopped(stopped),

        .o_initial_sampling(initial_sampling),
        .o_start_tracing(start_tracing),

        .o_halted(o_halted)
    );

    Position_Feedback_Speed_Calculator next_speed_calculator (
        .i_sys_clock(i_sys_clock),

        .i_reset(i_reset),

        .i_set_feedback_interval (i_set_t && i_set_t_type == T_TYPE_FEEDBACK_INTERVAL),
        .i_feedback_interval_bits(i_set_t_bits[15:0]),

        .i_save_speed(i_save_speed),
        .i_speed_level(i_speed_level),
        .i_reciprocal_of_speed(i_reciprocal_of_speed),

        .i_position_feedback(i_position_feedback),

        .i_initial_sampling(initial_sampling),
        .i_start_tracing(start_tracing),

        .i_switch_to_next(i_switch_to_next),

        .o_next_t(o_next_t),
        .o_next_emit_pulse(o_next_emit_pulse),
        .o_next_reverse_direction(o_next_reverse_direction),

        .o_stopped(stopped)
    );


    // Position_Feedback_Next_Emit_Time_Calculator emit_time_calculator ();


    // reg  [19:0] next_emit_time;
    // wire [19:0] current_interval_plus_current_time;

    // Adder next_emit_time_calculator (
    //     .DataA ({46'd0, current_interval}),
    //     .DataB ({32'd0, current_time}),
    //     .Result(current_interval_plus_current_time)
    // );

    // always @(posedge i_sys_clock) begin
    //     if (next_emit_time_calculated) begin
    //         next_emit_time <= current_interval_plus_current_time;
    //     end
    // end

    // reg next_stopped;
    // reg current_stopped;
    // always @(posedge i_sys_clock) begin
    //     if (i_initial_sampling) begin
    //         current_stopped <= 1;
    //     end
    //     if (is_under_tracing) begin
    //         if (i_start_tracing || i_switch_to_next) begin
    //             current_stopped <= next_stopped;
    //         end
    //     end
    // end

    // reg [8:0] current_speed_level;

    // always @(posedge i_sys_clock) begin
    //     if (i_initial_sampling) begin
    //         current_speed_level <= 0;
    //     end
    //     // TODO: 一直停止，第一次切换
    //     if (is_under_tracing) begin
    //         if (i_start_tracing || i_switch_to_next) begin
    //             current_speed_level <= next_speed_level;
    //         end
    //     end
    // end

    // reg next_moving_in_positive_dir;
    // reg current_moving_in_positive_dir;

    // always @(posedge i_sys_clock) begin
    //     if (is_under_tracing) begin
    //         if (i_start_tracing || i_switch_to_next) begin
    //             current_moving_in_positive_dir <= next_moving_in_positive_dir;
    //         end
    //     end
    // end

    wire [8:0] next_speed_level_plus_one;

    Adder next_speed_add_1 (
        .DataA (next_speed_level),
        .DataB (1),
        .Result(next_speed_level_plus_one)
    );

    wire [8:0] next_speed_level_minus_one;

    Adder next_speed_minus_1 (
        .DataA (next_speed_level),
        .DataB (64'hffffffffffffffff),
        .Result(next_speed_level_minus_one)
    );

    wire is_min_speed = next_speed_level == 0;
    wire is_max_speed = next_speed_level == 9'h1ff;
endmodule


module Position_Feedback_Tracing_Director (
    input i_sys_clock,
    input i_reset,
    input i_set_t,
    input [1:0] i_set_t_type,
    input [31:0] i_set_t_bits,

    input i_start_motion,
    input i_force_stop,

    input i_stopped,

    output o_initial_sampling,
    output o_start_tracing,
    output o_finish_tracing,

    output o_halted
);

    reg [31:0] initial_sampling_time;

    always @(posedge i_sys_clock) begin
        if (i_set_t && i_set_t_type == `T_TYPE_INITIAL_SAMPLING_TIME) begin
            initial_sampling_time <= i_set_t_bits;
        end
    end

    reg [31:0] tracing_start_time;

    always @(posedge i_sys_clock) begin
        if (i_set_t && i_set_t_type == `T_TYPE_TRACING_START_TIME) begin
            tracing_start_time <= i_set_t_bits;
        end
    end

    reg [31:0] tracing_end_time;

    always @(posedge i_sys_clock) begin
        if (i_set_t && i_set_t_type == `T_TYPE_TRACING_END_TIME) begin
            tracing_end_time <= i_set_t_bits;
        end
    end

    reg [31:0] time_counter;
    reg [31:0] time_counter_minus_one;

    Adder counting_down (
        .DataA (time_counter),
        .DataB (64'hffffffffffffffff),
        .Result(time_counter_minus_one)
    );

    wire time_reached = time_counter[31:16] == 0 && time_counter[15:0] == 0;

    localparam STAGE_IDLE = 0;
    localparam STAGE_AWAITING_INITIAL_SAMPLING = 1;
    localparam STAGE_AWAITING_TRACING_START = 2;
    localparam STAGE_AWAITING_TRACING_END = 3;
    localparam STAGE_AWAITING_TRACER_STOPPING = 4;
    reg [2:0] stage;

    always @(posedge i_sys_clock) begin
        if (i_start_motion) begin
            time_counter <= initial_sampling_time;
        end
        if (stage == STAGE_AWAITING_INITIAL_SAMPLING) begin
            if (time_reached) begin
                time_counter <= tracing_start_time;
            end else begin
                time_counter <= time_counter_minus_one;
            end
        end
        if (stage == STAGE_AWAITING_TRACING_START) begin
            if (time_reached) begin
                time_counter <= tracing_end_time;
            end else begin
                time_counter <= time_counter_minus_one;
            end
        end
        if (stage == STAGE_AWAITING_TRACING_END) begin
            time_counter <= time_counter_minus_one;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            stage <= STAGE_IDLE;
        end
        if (i_start_motion) begin
            stage <= STAGE_AWAITING_INITIAL_SAMPLING;
        end
        case (stage)
            STAGE_AWAITING_INITIAL_SAMPLING: begin
                if (time_reached) begin
                    stage <= STAGE_AWAITING_TRACING_START;
                end
                if (i_force_stop) begin
                    stage <= STAGE_IDLE;
                end
            end
            STAGE_AWAITING_TRACING_START: begin
                if (time_reached) begin
                    stage <= STAGE_AWAITING_TRACING_END;
                end
                if (i_force_stop) begin
                    stage <= STAGE_IDLE;
                end
            end
            STAGE_AWAITING_TRACING_END: begin
                if (time_reached) begin
                    stage <= STAGE_AWAITING_TRACER_STOPPING;
                end
                if (i_force_stop) begin
                    stage <= STAGE_AWAITING_TRACER_STOPPING;
                end
            end
            STAGE_AWAITING_TRACER_STOPPING: begin
                if (i_stopped) begin
                    stage <= STAGE_IDLE;
                end
            end
        endcase
    end

    reg initial_sampling;
    assign o_initial_sampling = initial_sampling;

    always @(posedge i_sys_clock) begin
        if (initial_sampling) begin
            initial_sampling <= 0;
        end
        if (stage == STAGE_AWAITING_INITIAL_SAMPLING && time_reached) begin
            initial_sampling <= 1;
        end
    end

    reg start_tracing;
    assign o_start_tracing = start_tracing;

    always @(posedge i_sys_clock) begin
        if (start_tracing) begin
            start_tracing <= 0;
        end
        if (stage == STAGE_AWAITING_TRACING_START && time_reached) begin
            start_tracing <= 1;
        end
    end

    reg finish_tracing;
    assign o_finish_tracing = finish_tracing;

    always @(posedge i_sys_clock) begin
        if (finish_tracing) begin
            finish_tracing <= 0;
        end
        if (stage == STAGE_AWAITING_TRACING_END && time_reached) begin
            finish_tracing <= 1;
        end
    end

endmodule




