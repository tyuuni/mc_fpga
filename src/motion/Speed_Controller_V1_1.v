`include "../include/config.vh"
`include "./config.vh"

module Speed_Controller_V1_1 (
    input i_sys_clock,

    input i_reset,
    input i_start,
    input i_start_keep_speed,

    input i_is_under_motion,
    input i_limit_triggered,
    input i_force_stop,
    input i_switch_to_next,

    output o_halted,

    input i_has_next_motion,
    input [35:0] i_next_motion_bits,
    output o_read_next_motion_bits,

    output [19:0] o_next_t,
    output o_next_emit_pulse
);
    reg force_stop;
    reg is_under_motion;
    reg limit_triggered;

    always @(posedge i_sys_clock) begin
        is_under_motion <= i_is_under_motion;
        limit_triggered <= i_limit_triggered;
        force_stop <= i_force_stop;
    end

    reg should_read_next_motion_bits;

    reg read_next_motion_bits;
    reg read_next_motion_bits_delay1;
    reg has_read_next_motion_bits;
    reg next_motion_bits_ready;
    assign o_read_next_motion_bits = read_next_motion_bits;

    always @(posedge i_sys_clock) begin
        if (should_read_next_motion_bits) begin
            read_next_motion_bits <= i_has_next_motion;
        end else begin
            read_next_motion_bits <= 0;
        end
        read_next_motion_bits_delay1 <= read_next_motion_bits;
        has_read_next_motion_bits <= read_next_motion_bits_delay1;
        next_motion_bits_ready <= has_read_next_motion_bits;
    end

    localparam STAGE_IDLE = 0;
    localparam STAGE_GETTING_EMIT_TIME = 1;
    localparam STAGE_GETTING_T = 2;
    localparam STAGE_GETTING_DT = 3;
    localparam STAGE_GETTING_DDT = 4;
    reg [2:0] stage;

    localparam MODE_IDLE = 0;
    localparam MODE_PARSING_T = 1;
    localparam MODE_PARSING_DT = 2;
    localparam MODE_PARSING_DDT = 3;
    localparam MODE_END_OF_MOTION = 4;
    reg [2:0] mode;

    reg next_t_prepared;
    
    reg sign_nonnegative_mode;
    reg sign_normal_mode;
    reg [5:1] bit_mode;
    reg [6:0] command_count;

    wire [6:0] command_count_minus_one;
    Adder count_decrement (
        .DataA(command_count),
        .DataB(64'hffffffffffffffff),
        .Result(command_count_minus_one)
    );

    reg command_shifted;
    reg [4:0] command_shifts;
    reg [35:0] motion;
    reg motion_valid;


    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            command_shifted <= 1;
        end
        if (has_read_next_motion_bits) begin
            motion <= i_next_motion_bits;
            command_shifted <= 1;
        end
        if (!command_shifted && motion_valid) begin
            command_shifts <= command_shifts - 1;
            motion[32:0] <= { motion[31:0], 1'b0 };
            if (command_shifts == 1) begin
                command_shifted <= 1;
            end
        end
        if (should_calculate_next_t && command_shifted) begin
            if (stage == STAGE_IDLE && mode != MODE_IDLE) begin
                if (mode == MODE_PARSING_T) begin
                    command_shifted <= 1;
                end else begin
                    command_shifted <= 0;
                end
                if (mode == MODE_PARSING_DT) begin
                    if (bit_mode[1]) begin
                        command_shifts <= 1;
                    end else begin
                        command_shifts <= 13;
                    end
                end else begin
                    if (bit_mode[1]) begin
                        command_shifts <= 1;
                    end
                    if (bit_mode[2]) begin
                        command_shifts <= 2;
                    end
                    if (bit_mode[3]) begin
                        command_shifts <= 3;
                    end
                    if (bit_mode[4]) begin
                        command_shifts <= 4;
                    end
                    if (bit_mode[5]) begin
                        command_shifts <= 5;
                    end
                end
            end
        end
    end

    reg stopping_phase;

    wire should_calculate_next_t = !next_t_prepared && !stopping_phase && motion_valid;

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            mode <= MODE_IDLE;
            motion_valid <= 0;
        end
        if (i_reset) begin
            should_read_next_motion_bits <= 0;
        end
        if (i_start) begin
            should_read_next_motion_bits <= 1;
        end
        if (should_read_next_motion_bits & i_has_next_motion) begin
            should_read_next_motion_bits <= 0;
        end
        if (stage == STAGE_IDLE && mode != MODE_IDLE) begin
            if (should_calculate_next_t) begin
                if (command_shifted) begin
                    command_count <= command_count_minus_one;
                    if (command_count == 1) begin
                        mode <= MODE_IDLE;
                        motion_valid <= 0;
                        should_read_next_motion_bits <= 1;
                    end
                end
            end
        end
        if (next_motion_bits_ready) begin
            motion_valid <= 1;
            if (motion[35]) begin
                mode <= MODE_PARSING_DDT;
                sign_normal_mode <= 1;
                case (motion[34:33])
                    2'b00: begin
                        bit_mode <= 5'b00010;
                        command_count <= 16;
                    end
                    2'b01: begin
                        bit_mode <= 5'b00100;
                        command_count <= 11;
                    end
                    2'b10: begin
                        bit_mode <= 5'b01000;
                        command_count <= 8;
                    end
                    2'b11: begin
                        bit_mode <= 5'b10000;
                        command_count <= 6;
                    end
                endcase
            end else begin
                sign_normal_mode <= 0;
                case (motion[34:33])
                    2'b00: begin
                        if (motion[32]) begin
                            mode <= MODE_END_OF_MOTION;
                        end else begin
                            mode <= MODE_PARSING_T;
                        end
                        bit_mode <= 5'b00000;
                        command_count <= 1;
                    end
                    2'b01: begin
                        mode <= MODE_PARSING_DT;
                        if (motion[32]) begin
                            bit_mode <= 5'b00001;
                            sign_nonnegative_mode <= motion[31];
                            command_count <= 31;
                        end else begin
                            bit_mode <= 5'b00000;
                            command_count <= 2;
                        end
                    end
                    2'b10: begin
                        mode <= MODE_PARSING_DDT;
                        sign_normal_mode <= 0;
                        sign_nonnegative_mode <= 1;
                        if (motion[32]) begin
                            bit_mode <= 5'b00010;
                            command_count <= 16;
                        end else begin
                            bit_mode <= 5'b00001;
                            command_count <= 32;
                        end
                    end
                    2'b11: begin
                        mode <= MODE_PARSING_DDT;
                        sign_normal_mode <= 0;
                        sign_nonnegative_mode <= 0;
                        if (motion[32]) begin
                            bit_mode <= 5'b00010;
                            command_count <= 16;
                        end else begin
                            bit_mode <= 5'b00001;
                            command_count <= 32;
                        end
                    end
                endcase
            end
        end
    end

    reg [19:0] emit_time;
    reg [19:0] t;
    reg [19:0] dt;
    reg [19:0] ddt;

    assign o_next_t = emit_time;

    wire [19:0] next_emit_time;
    wire [19:0] next_t;
    wire [19:0] next_dt;
    wire [19:0] next_ddt;

    Adder adder_emit_time (
        .DataA(emit_time),
        .DataB(t),
        .Result(next_emit_time)
    );

    Adder adder_t (
        .DataA(t),
        .DataB(dt),
        .Result(next_t)
    );

    Adder adder_dt (
        .DataA(dt),
        .DataB(ddt),
        .Result(next_dt)
    );

     Adder adder_ddt (
        .DataA(ddt),
        .DataB(64'd1),
        .Result(next_ddt)
    );
    
    reg should_set_t;
    reg next_should_emit_pulse;
    assign o_next_emit_pulse = next_should_emit_pulse;

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            emit_time <= 0;
            t <= 0;
            dt <= 0;
            next_t_prepared <= 0;
            stage <= STAGE_IDLE;
        end
        if (i_switch_to_next) begin
            next_t_prepared <= 0;
        end
        if (stage == STAGE_GETTING_DDT) begin
            ddt <= next_ddt;
            stage <= STAGE_GETTING_DT;
        end
        if (stage == STAGE_GETTING_DT) begin
            dt <= next_dt;
            if (should_set_t) begin
                stage <= STAGE_GETTING_T;
            end else begin
                stage <= STAGE_IDLE;
            end
        end
        if (stage == STAGE_GETTING_T) begin
            t <= next_t;
            stage <= STAGE_GETTING_EMIT_TIME;
        end
        if (stage == STAGE_GETTING_EMIT_TIME) begin
            emit_time <= next_emit_time;
            stage <= STAGE_IDLE;
            next_t_prepared <= 1;
        end
        if (should_calculate_next_t && command_shifted) begin
            if (stage == STAGE_IDLE) begin
                case (mode)
                    MODE_PARSING_T: begin
                        t <= motion[19:0];
                        next_should_emit_pulse <= motion[20];
                        if (motion[21]) begin
                            stage <= STAGE_GETTING_EMIT_TIME;
                        end
                    end
                    MODE_PARSING_DT: begin
                        stage <= STAGE_GETTING_T;
                        if (bit_mode[1]) begin
                            if (sign_nonnegative_mode) begin
                                dt[19:1] <= 0;
                                dt[0] <= motion[30];
                            end else begin
                                if (motion[30]) begin
                                    dt <= 20'hfffff;
                                end else begin
                                    dt <= 0;
                                end
                            end
                            next_should_emit_pulse <= 1;
                            should_set_t <= 1;
                        end else begin
                            if (motion[23]) begin
                                dt[19:10] <= 11'h7ff;
                            end else begin
                                dt[19:10] <= 0;
                            end
                            dt[9:0] <= motion[22:13];
                            next_should_emit_pulse <= motion[24];
                            should_set_t <= motion[25];
                        end
                    end
                    MODE_PARSING_DDT: begin
                        stage <= STAGE_GETTING_DT;
                        should_set_t <= 1;
                        next_should_emit_pulse <= 1;
                        if (bit_mode[1]) begin
                            if (sign_nonnegative_mode) begin
                                ddt[19:1] <= 0;
                                ddt[0] <= motion[31];
                            end else begin
                                if (motion[31]) begin
                                    ddt <= 20'hfffff;
                                end else begin
                                    ddt <= 0;
                                end
                            end
                        end
                        if (bit_mode[2]) begin
                            if (sign_normal_mode) begin
                                ddt[0] <= motion[30];
                                if (motion[31]) begin
                                    ddt[19:1] <= 19'h7ffff;
                                end else begin
                                    ddt[19:1] <= 0;
                                end
                            end else begin
                                if (sign_nonnegative_mode) begin
                                    ddt[19:2] <= 0;
                                    ddt[1:0] <= motion[31:30];
                                end else begin
                                    if (motion[31:30] == 0) begin
                                        ddt <= 0;
                                    end else begin
                                        ddt[1:0] <= motion[31:30];
                                        ddt[19:2] <= 18'h3ffff;
                                    end
                                end
                            end
                        end
                        if (bit_mode[3]) begin
                            ddt[2:0] <= motion[32:30];
                            if (motion[32]) begin
                                ddt[19:3] <= 17'h1ffff;
                            end else begin
                                ddt[19:3] <= 0;
                            end
                        end
                        if (bit_mode[4]) begin
                            ddt[3:0] <= motion[31:28];
                            if (motion[31]) begin
                                ddt[19:4] <= 16'hffff;
                            end else begin
                                ddt[19:4] <= 0;
                            end
                        end
                        if (bit_mode[5]) begin
                            ddt[4:0] <= motion[29:25];
                            if (motion[29]) begin
                                ddt[19:5] <= 15'h7fff;
                            end else begin
                                ddt[19:5] <= 0;
                            end
                        end
                    end
                    MODE_END_OF_MOTION: begin
                        next_should_emit_pulse <= 0;
                        next_t_prepared <= 0;
                    end
                endcase
            end
        end
        if (is_under_motion && !stopping_phase) begin
            if (limit_triggered || force_stop || (!next_t_prepared && i_switch_to_next && stop_on_invalid_instruction)) begin
                ddt <= 0;
                stage <= STAGE_GETTING_DDT;
                next_t_prepared <= 0;
                should_set_t <= 1;
            end
        end
        if (i_switch_to_next && !next_t_prepared && stopping_phase) begin
            if (stage == STAGE_IDLE) begin
                stage <= STAGE_GETTING_DDT;
                if (t[19:18] != 0) begin
                    next_should_emit_pulse <= 0;
                end else begin
                    next_should_emit_pulse <= 1;
                end
            end
        end
    end

    reg halted;
    assign o_halted = halted;

    reg stop_on_invalid_instruction;

    localparam CAUSE_LIMIT_TRIGGERED = 0;
    localparam CAUSE_MOTION_EXHAUSTED = 1;
    localparam CAUSE_MANUAL = 2;
    localparam CAUSE_NATURAL_STOP = 3;
    reg [1:0] cause_of_stopping;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            halted <= 1;
        end
        if (i_start) begin
            halted <= 0;
            stopping_phase <= 0;
        end
        if (i_start) begin
            if (i_start_keep_speed) begin
                stop_on_invalid_instruction <= 0;
            end else begin
                stop_on_invalid_instruction <= 1;
            end
        end
        if (is_under_motion && !stopping_phase) begin
            if (limit_triggered || force_stop || (!next_t_prepared && i_switch_to_next && stop_on_invalid_instruction)) begin
                stopping_phase <= 1;
                if (!next_should_emit_pulse) begin
                    halted <= 1;
                end
            end
        end
        if (is_under_motion && !stopping_phase) begin
            if (limit_triggered) begin
                cause_of_stopping <= CAUSE_LIMIT_TRIGGERED;
            end
            if (force_stop) begin
                cause_of_stopping <= CAUSE_MANUAL;
            end
            if (!next_t_prepared && i_switch_to_next && stop_on_invalid_instruction) begin
                cause_of_stopping <= CAUSE_MOTION_EXHAUSTED;
            end
            if (should_calculate_next_t && mode == MODE_END_OF_MOTION) begin
                cause_of_stopping <= CAUSE_NATURAL_STOP;
            end
        end
        
        if (is_under_motion) begin
            if (stopping_phase && !next_should_emit_pulse && i_switch_to_next) begin
                halted <= 1;
            end
        end
    end


endmodule