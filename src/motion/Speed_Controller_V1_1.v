`include "../include/config.vh"
`include "./config.vh"

module Speed_Controller_V1_1 (
    input i_sys_clock,

    input i_reset,
    input i_start,

    input i_initial_switch,
    input i_start_motion,
    input i_limit_triggered,
    input i_force_stop,
    input i_switch_to_next,

    output o_halted,
    output [2:0] o_cause_of_stop,

    input i_has_next_motion,
    input [35:0] i_next_motion_bits,
    output o_read_next_motion_bits,

    output [19:0] o_next_t,
    output o_next_emit_pulse,
    output o_next_reverse_direction
);

    reg prepare_next_command;
    wire next_command_prepared;
    wire is_type_t;
    wire is_type_dt;
    wire is_type_ddt;
    wire [19:0] parsed_t;
    wire [19:0] parsed_dt;
    wire [19:0] parsed_ddt;
    wire parsed_next_emit_pulse;
    wire parsed_next_reverse_direction;
    wire is_termination;
    wire keep_speed;

    Motion_Command_Reader command_reader (
        .i_sys_clock(i_sys_clock),

        .i_reset(i_reset),
        .i_start(i_start),

        .i_has_next_motion(i_has_next_motion),
        .i_next_motion_bits(i_next_motion_bits),
        .o_read_next_motion_bits(o_read_next_motion_bits),

        .i_prepare_next(prepare_next_command),

        .o_ready(next_command_prepared),
        .o_type_t(is_type_t),
        .o_type_dt(is_type_dt),
        .o_type_ddt(is_type_ddt),
        .o_ddt(parsed_ddt),
        .o_dt(parsed_dt),
        .o_t(parsed_t),
        .o_next_emit_pulse(parsed_next_emit_pulse),
        .o_next_reverse_direction(parsed_next_reverse_direction),
        .o_terminate(is_termination),
        .o_keep_speed(keep_speed)
    );

    reg is_under_motion;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_motion <= 0;
        end
        if (i_start_motion) begin
            is_under_motion <= 1;
        end
    end


    localparam STAGE_IDLE = 0;
    localparam STAGE_WAITING_MOTION_COMMAND = 1;
    localparam STAGE_GETTING_DDT = 2;
    localparam STAGE_GETTING_DT = 3;
    localparam STAGE_GETTING_T = 4;
    localparam STAGE_GETTING_EMIT_TIME = 5;
    localparam STAGE_WAITING_FOR_NEXT = 6;
    localparam STAGE_ABNORMALY_TERMINATERD = 7;
    localparam STAGE_NATRAULLY_TERMINATED = 8;
    localparam STAGE_WAITING_FOR_TERMINATION = 9;
    reg [3:0] stage;

    always @(posedge i_sys_clock) begin
        if (prepare_next_command) begin
            prepare_next_command <= 0;
        end
        if (stage == STAGE_WAITING_MOTION_COMMAND) begin
            if (next_command_prepared) begin
                prepare_next_command <= 1;
            end
        end
    end

    reg is_using_lazy_next_emit_time;
    always @(posedge i_sys_clock) begin
        if (stage == STAGE_GETTING_EMIT_TIME) begin
            is_using_lazy_next_emit_time <= 0;
        end
        if (stage == STAGE_WAITING_FOR_NEXT) begin
            if (i_switch_to_next) begin
                is_using_lazy_next_emit_time <= 1;
            end
        end
    end

    reg abnormal_stopping_phase;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_start) begin
            abnormal_stopping_phase <= 0;
        end
        if (is_under_motion) begin
            if (i_limit_triggered || i_force_stop) begin
                abnormal_stopping_phase <= 1;
            end
        end
        if (is_using_lazy_next_emit_time) begin
            if (i_switch_to_next) begin
                abnormal_stopping_phase <= 1;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            stage <= STAGE_IDLE;
        end
        if (i_start) begin
            stage <= STAGE_WAITING_MOTION_COMMAND;
        end
        case (stage)
            STAGE_WAITING_MOTION_COMMAND: begin
                if (abnormal_stopping_phase) begin
                    stage <= STAGE_GETTING_DDT;
                end else if (next_command_prepared) begin
                    if (is_termination) begin
                        stage <= STAGE_WAITING_FOR_TERMINATION;
                    end
                    if (keep_speed || is_type_t) begin
                        stage <= STAGE_GETTING_EMIT_TIME;
                    end
                    if (is_type_dt) begin
                        stage <= STAGE_GETTING_T;
                    end
                    if (is_type_ddt) begin
                        stage <= STAGE_GETTING_DT;
                    end
                end
            end
            STAGE_GETTING_DDT: begin
                stage <= STAGE_GETTING_DT;
            end
            STAGE_GETTING_DT: begin
                stage <= STAGE_GETTING_T;
            end
            STAGE_GETTING_T: begin
                stage <= STAGE_GETTING_EMIT_TIME;
            end
            STAGE_GETTING_EMIT_TIME: begin
                stage <= STAGE_WAITING_FOR_NEXT;
            end
            STAGE_WAITING_FOR_NEXT: begin
                if (i_initial_switch) begin
                    stage <= STAGE_WAITING_MOTION_COMMAND;
                end
                if (i_switch_to_next) begin
                    if (abnormal_stopping_phase) begin
                        if (t[19:18] != 0) begin
                            stage <= STAGE_GETTING_DDT;
                        end else begin
                            stage <= STAGE_ABNORMALY_TERMINATERD;
                        end
                    end else begin
                        stage <= STAGE_WAITING_MOTION_COMMAND;
                    end
                end
            end
            STAGE_WAITING_FOR_TERMINATION: begin
                if (i_switch_to_next) begin
                    stage <= STAGE_NATRAULLY_TERMINATED;
                end
            end
        endcase
    end


    reg [19:0] emit_time;
    reg [19:0] output_emit_time;

    assign o_next_t = output_emit_time;

    reg  [19:0] t;

    wire [19:0] next_emit_time;

    Adder adder_emit_time (
        .DataA (emit_time),
        .DataB (t),
        .Result(next_emit_time)
    );

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            emit_time <= 0;
        end
        if (stage == STAGE_GETTING_EMIT_TIME) begin
            output_emit_time <= next_emit_time;
        end
        if (stage == STAGE_WAITING_FOR_NEXT) begin
            if (i_switch_to_next) begin
                emit_time <= output_emit_time;
                output_emit_time <= next_emit_time;
            end
        end
    end

    reg  [19:0] dt;
    wire [19:0] next_t;

    Adder adder_t (
        .DataA (t),
        .DataB (dt),
        .Result(next_t)
    );

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            t <= 0;
        end
        if (stage == STAGE_WAITING_MOTION_COMMAND) begin
            if (next_command_prepared && is_type_t) begin
                t <= parsed_t;
            end
        end
        if (stage == STAGE_GETTING_T) begin
            t <= next_t;
        end
    end

    reg  [19:0] ddt;
    wire [19:0] next_dt;

    Adder adder_dt (
        .DataA (dt),
        .DataB (ddt),
        .Result(next_dt)
    );

    reg delayed_abnormal_stopping_phase;

    always @(posedge i_sys_clock) begin
        delayed_abnormal_stopping_phase <= abnormal_stopping_phase;
    end

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            dt <= 0;
        end
        if (stage == STAGE_WAITING_MOTION_COMMAND) begin
            if (next_command_prepared && is_type_dt) begin
                dt <= parsed_dt;
            end
        end
        if (stage == STAGE_GETTING_DT) begin
            dt <= next_dt;
        end
        if (!delayed_abnormal_stopping_phase && abnormal_stopping_phase) begin
            dt <= 0;
        end
    end

    wire [19:0] next_ddt;

    Adder adder_ddt (
        .DataA (ddt),
        .DataB (64'd1),
        .Result(next_ddt)
    );

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            ddt <= 0;
        end
        if (stage == STAGE_WAITING_MOTION_COMMAND) begin
            if (next_command_prepared && is_type_ddt) begin
                ddt <= parsed_ddt;
            end
        end
        // 10MHz以下需要优化减速逻辑
        if (stage == STAGE_GETTING_DDT) begin
            ddt <= next_ddt;
        end
        if (!delayed_abnormal_stopping_phase && abnormal_stopping_phase) begin
            ddt <= 0;
        end
    end


    reg next_emit_pulse;
    assign o_next_emit_pulse = next_emit_pulse;

    always @(posedge i_sys_clock) begin
        if (!abnormal_stopping_phase) begin
            if (stage == STAGE_WAITING_MOTION_COMMAND) begin
                if (next_command_prepared) begin
                    next_emit_pulse <= parsed_next_emit_pulse;
                end
            end
        end else begin
            if (t[19:18] != 0) begin
                next_emit_pulse <= 0;
            end
        end
    end

    reg next_reverse_direction;
    assign o_next_reverse_direction = next_reverse_direction;

    always @(posedge i_sys_clock) begin
        if (!abnormal_stopping_phase) begin
            if (stage == STAGE_WAITING_MOTION_COMMAND) begin
                if (next_command_prepared) begin
                    next_reverse_direction <= parsed_next_reverse_direction;
                end
            end
        end else begin
            next_reverse_direction <= 0;
        end
    end

    reg halted;
    assign o_halted = halted;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            halted <= 1;
        end
        if (i_start) begin
            halted <= 0;
        end
        if (stage == STAGE_NATRAULLY_TERMINATED || stage == STAGE_ABNORMALY_TERMINATERD) begin
            halted <= 1;
        end

    end

    localparam CAUSE_UNDEFINED = 0;
    localparam CAUSE_NATURAL_STOP = 1;
    localparam CAUSE_LIMIT_TRIGGERED = 2;
    localparam CAUSE_MANUAL = 3;
    localparam CAUSE_MOTION_COMMAND_EXHAUSTED = 4;
    reg [2:0] cause_of_stopping;

    assign o_cause_of_stop = cause_of_stopping;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_start) begin
            cause_of_stopping <= CAUSE_UNDEFINED;
        end
        if (stage == STAGE_NATRAULLY_TERMINATED) begin
            cause_of_stopping <= CAUSE_NATURAL_STOP;
        end
        if (is_under_motion && cause_of_stopping == CAUSE_UNDEFINED) begin
            if (i_limit_triggered) begin
                cause_of_stopping <= CAUSE_LIMIT_TRIGGERED;
            end else if (i_force_stop) begin
                cause_of_stopping <= CAUSE_MANUAL;
            end
            if (is_using_lazy_next_emit_time) begin
                if (i_switch_to_next) begin
                    cause_of_stopping <= CAUSE_MOTION_COMMAND_EXHAUSTED;
                end
            end
        end
    end


endmodule


module Motion_Command_Reader (
    input i_sys_clock,

    input i_reset,
    input i_start,

    input i_has_next_motion,
    input [35:0] i_next_motion_bits,
    output o_read_next_motion_bits,

    input i_prepare_next,

    output o_ready,
    output o_type_t,
    output o_type_dt,
    output o_type_ddt,
    output [19:0] o_ddt,
    output [19:0] o_dt,
    output [19:0] o_t,
    output o_next_emit_pulse,
    output o_next_reverse_direction,
    output o_terminate,
    output o_keep_speed
);

    localparam STAGE_IDLE = 0;
    localparam STAGE_READ_ENABLED = 1;
    localparam STAGE_WAITING_FOR_MOTION_BITS = 2;
    localparam STAGE_READ_MOTION_BITS = 3;
    localparam STAGE_PARSING_TYPE_AND_MODE = 4;
    localparam STAGE_GETTING_T_DT_DDT = 5;
    localparam STAGE_WAITING_FOR_READ = 6;
    localparam STAGE_SHIFTING_CURRENT = 7;
    localparam STAGE_EXHAUSTED = 8;
    localparam STAGE_ENDED = 9;

    reg [3:0] stage;

    reg [4:0] command_count;

    reg motion_valid;
    always @(posedge i_sys_clock) begin
        motion_valid <= command_count != 0;
    end

    reg read_next_motion_bits;
    assign o_read_next_motion_bits = read_next_motion_bits;

    // 与stage同步，可提前一个时钟拿到结果
    always @(posedge i_sys_clock) begin
        if (read_next_motion_bits) begin
            read_next_motion_bits <= 0;
        end
        if (i_start) begin
            read_next_motion_bits <= i_has_next_motion;
        end
        if (stage == STAGE_WAITING_FOR_READ) begin
            if (i_prepare_next) begin
                if (!motion_valid && !is_termination) begin
                    read_next_motion_bits <= i_has_next_motion;
                end
            end

        end
    end

    reg [4:0] command_shifts;
    reg command_shifted;

    always @(posedge i_sys_clock) begin
        if (command_shifted) begin
            command_shifted <= 0;
        end
        if (stage == STAGE_SHIFTING_CURRENT) begin
            if (command_shifts == 1) begin
                command_shifted <= 1;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            stage <= STAGE_IDLE;
        end
        if (i_start) begin
            if (i_has_next_motion) begin
                stage <= STAGE_READ_ENABLED;
            end else begin
                stage <= STAGE_EXHAUSTED;
            end
        end
        case (stage)
            STAGE_READ_ENABLED: begin
                stage <= STAGE_WAITING_FOR_MOTION_BITS;
            end
            STAGE_WAITING_FOR_MOTION_BITS: begin
                stage <= STAGE_READ_MOTION_BITS;
            end
            STAGE_READ_MOTION_BITS: begin
                stage <= STAGE_PARSING_TYPE_AND_MODE;
            end
            STAGE_PARSING_TYPE_AND_MODE: begin
                stage <= STAGE_GETTING_T_DT_DDT;
            end
            STAGE_GETTING_T_DT_DDT: begin
                if (is_exhausted) begin
                    stage <= STAGE_EXHAUSTED;
                end else begin
                    stage <= STAGE_WAITING_FOR_READ;
                end
            end
            STAGE_WAITING_FOR_READ: begin
                if (i_prepare_next) begin
                    if (is_termination || keep_speed_forever) begin
                        stage <= STAGE_ENDED;
                    end else if (motion_valid) begin
                        stage <= STAGE_SHIFTING_CURRENT;
                    end else begin
                        if (i_has_next_motion) begin
                            stage <= STAGE_READ_ENABLED;
                        end else begin
                            stage <= STAGE_EXHAUSTED;
                        end
                    end
                end
            end
            STAGE_SHIFTING_CURRENT: begin
                if (command_shifted) begin
                    stage <= STAGE_GETTING_T_DT_DDT;
                end
            end
        endcase

    end

    reg [35:0] motion;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_READ_MOTION_BITS) begin
            motion <= i_next_motion_bits;
        end
        if (stage == STAGE_SHIFTING_CURRENT && !command_shifted) begin
            motion[32:0] <= {motion[31:0], 1'b0};
        end
    end

    reg [5:1] bit_mode;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35]) begin
                case (motion[34:33])
                    2'b00: begin
                        bit_mode <= 5'b00010;
                    end
                    2'b01: begin
                        bit_mode <= 5'b00100;
                    end
                    2'b10: begin
                        bit_mode <= 5'b01000;
                    end
                    2'b11: begin
                        bit_mode <= 5'b10000;
                    end
                endcase
            end else begin
                if (motion[34]) begin
                    if (motion[33]) begin
                        bit_mode <= 5'b00010;
                    end else begin
                        bit_mode <= 5'b00001;
                    end
                end else begin
                    if (motion[33:32] == TYPE_DT_1BIT_HEAD) begin
                        bit_mode <= 5'b00001;
                    end else begin
                        bit_mode <= 5'b00000;
                    end
                end
            end
        end
    end


    localparam TYPE_T_HEAD = 0;
    localparam TYPE_SPECIAL_COMMAND = 1;
    localparam TYPE_SPECIAL_TERMINATE = 0;
    localparam TYPE_SPECIAL_KEEP_SPEED = 1;
    localparam TYPE_DT_1BIT_HEAD = 3;
    localparam TYPE_DT_13BITS_HEAD = 2;

    reg is_exhausted;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35:32] == TYPE_SPECIAL_COMMAND && motion[30]) begin
                is_exhausted <= 1;
            end else begin
                is_exhausted <= 0;
            end
        end
    end

    reg is_termination;
    assign o_terminate = is_termination;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35:32] == TYPE_SPECIAL_COMMAND && motion[31] == TYPE_SPECIAL_TERMINATE) begin
                is_termination <= 1;
            end else begin
                is_termination <= 0;
            end
        end
    end

    reg keep_speed_forever;
    assign o_keep_speed = keep_speed_forever;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35:32] == TYPE_SPECIAL_COMMAND && motion[31] == TYPE_SPECIAL_KEEP_SPEED) begin
                keep_speed_forever <= 1;
            end else begin
                keep_speed_forever <= 0;
            end
        end
    end


    reg is_type_t;
    assign o_type_t = is_type_t;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35:32] == TYPE_T_HEAD) begin
                is_type_t <= 1;
            end else begin
                is_type_t <= 0;
            end
        end
    end

    reg is_type_dt;
    assign o_type_dt = is_type_dt;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            // equivalent to motion[35:32] == TYPE_DT_1BIT_HEAD || motion[35:32] == TYPE_DT_13BITS_HEAD
            if (motion[35:33] == 1) begin
                is_type_dt <= 1;
            end else begin
                is_type_dt <= 0;
            end
        end
    end

    reg is_type_ddt;
    assign o_type_ddt = is_type_ddt;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35:34] != 0) begin
                is_type_ddt <= 1;
            end else begin
                is_type_ddt <= 0;
            end
        end
    end

    wire [4:0] command_shifts_minus_one;
    Adder shifts_decrement (
        .DataA (command_shifts),
        .DataB (64'hffffffffffffffff),
        .Result(command_shifts_minus_one)
    );

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_SHIFTING_CURRENT && !command_shifted) begin
            command_shifts <= command_shifts_minus_one;
        end
        if (stage == STAGE_WAITING_FOR_READ) begin
            if (is_type_dt) begin
                if (bit_mode[1]) begin
                    command_shifts <= 1;
                end else begin
                    command_shifts <= 13;
                end
            end else begin  // 这里去掉多余的判断: is_type_ddt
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

    reg result_ready;
    assign o_ready = result_ready;

    always @(posedge i_sys_clock) begin
        if (i_start || i_reset) begin
            result_ready <= 0;
        end
        if (i_prepare_next) begin
            result_ready <= is_termination || keep_speed_forever;
        end
        if (stage == STAGE_GETTING_T_DT_DDT) begin
            result_ready <= !is_exhausted;
        end
    end

    wire [4:0] command_count_minus_one;
    Adder count_decrement (
        .DataA (command_count),
        .DataB (64'hffffffffffffffff),
        .Result(command_count_minus_one)
    );

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_SHIFTING_CURRENT) begin
            if (command_shifted) begin
                if (command_count != 0) begin
                    command_count <= command_count_minus_one;
                end
            end
        end
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35]) begin
                case (motion[34:33])
                    2'b00: begin
                        command_count <= 16 - 1;
                    end
                    2'b01: begin
                        command_count <= 11 - 1;
                    end
                    2'b10: begin
                        command_count <= 8 - 1;
                    end
                    2'b11: begin
                        command_count <= 6 - 1;
                    end
                endcase
            end else begin
                if (motion[34:33] == 0) begin
                    command_count <= 1 - 1;
                end else if (motion[34:33] == 1) begin
                    if (motion[32]) begin
                        command_count <= 31 - 1;
                    end else begin
                        command_count <= 2 - 1;
                    end
                end else if (motion[34:33] == 2) begin
                    command_count <= 32 - 1;
                end else begin
                    command_count <= 16 - 1;
                end
            end
        end
    end

    reg sign_normal_mode;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35]) begin
                sign_normal_mode <= 1;
            end else begin
                sign_normal_mode <= 0;
            end
        end
    end

    reg sign_nonnegative_mode;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_PARSING_TYPE_AND_MODE) begin
            if (motion[35:32] == TYPE_DT_1BIT_HEAD) begin
                sign_nonnegative_mode <= motion[31];
            end else begin
                sign_nonnegative_mode <= !motion[32];
            end
        end
    end

    reg [19:0] t;
    assign o_t = t;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_GETTING_T_DT_DDT) begin
            t <= motion[19:0];
        end
    end

    reg [19:0] dt;
    assign o_dt = dt;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_GETTING_T_DT_DDT) begin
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
            end else begin
                if (motion[23]) begin
                    dt[19:10] <= 11'h7ff;
                end else begin
                    dt[19:10] <= 0;
                end
                dt[9:0] <= motion[22:13];
            end
        end
    end

    reg [19:0] ddt;
    assign o_ddt = ddt;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_GETTING_T_DT_DDT) begin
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
                        ddt[1:0]  <= motion[31:30];
                    end else begin
                        if (motion[31:30] == 0) begin
                            ddt <= 0;
                        end else begin
                            ddt[1:0]  <= motion[31:30];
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
    end

    reg next_emit_pulse;
    assign o_next_emit_pulse = next_emit_pulse;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_GETTING_T_DT_DDT) begin
            if (is_type_t) begin
                next_emit_pulse <= motion[30];
            end else if (is_type_dt) begin
                if (bit_mode[1]) begin
                    next_emit_pulse <= 1;
                end else begin
                    next_emit_pulse <= motion[24];
                end
            end else if (is_type_ddt || keep_speed_forever) begin
                next_emit_pulse <= 1;
            end else begin
                next_emit_pulse <= 0;
            end
        end
    end


    reg next_reverse_direction;
    assign o_next_reverse_direction = next_reverse_direction;

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_GETTING_T_DT_DDT) begin
            if (is_type_t) begin
                next_reverse_direction <= motion[29];
            end else begin
                next_reverse_direction <= 0;
            end
        end
    end

endmodule
