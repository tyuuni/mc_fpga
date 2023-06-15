`include "./include/config.vh"
`include "./motion/config.vh"

module Central_Controller_V1_1 (
    input i_sys_clock,

    input i_cross_axis_command_buffer_has_next,
    output o_read_cross_axis_command,
    input i_decoded_cross_axis_command_ready,
    input [7:0] i_decoded_cross_axis_command_no,
    input [31:0] i_decoded_cross_axis_motion_time,
    input [2:0] i_decoded_cross_axis_axis1_transformation_label,
    input [2:0] i_decoded_cross_axis_axis2_transformation_label,
    input [2:0] i_decoded_cross_axis_axis3_transformation_label,

    output o_read_axis_motion_command,
    input i_axis_motion_command_ready,
    input [8 * (`MAX_MOTION_COMMAND_SIZE) - 1: 0] i_axis_motion_command_bits,

    output o_calculate,
    output o_calculate_time_overflows,
    output [31:0] o_cacluate_time,
    output [8 * (`MAX_MOTION_COMMAND_SIZE) - 1: 0] o_calculate_motion_command,

    input i_calculated,
    input [36:0] i_calculated_bits,

    input [`AXIS_NUMBER - 1:0] i_axis_stopped,
    output o_should_change_speed,
    output [1:0] o_axis_no_to_change_speed_for,
    output o_should_increase_speed,
    input i_speed_changed,
    input i_should_stop_after_change,
    input [17:0] i_reciprocal_of_speed,

    input [`AXIS_NUMBER - 1:0] i_axis_limit_triggered,
    output [`AXIS_NUMBER - 1:0] o_enable_pulses,

    // 模块控制信号及观测输出
    input i_reset,

    input i_start,
    input i_stop,

    output o_is_under_motion,
    output [7:0] o_command_no_under_execution,
    output [31:0] o_elapsed_time
);
    localparam STAGE_IDLE = 0;
    localparam STAGE_PREPRARE_COMMANDS = 1;
    localparam STAGE_INITIAL_CALCULATION = 2;
    localparam STAGE_EXECUTION = 3;

    reg [1:0] stage;

    assign o_is_under_motion = stage == STAGE_EXECUTION;

    localparam INITIAL_PREPARATION_TIME = 200;

    reg is_next_buffer_valid;
    reg should_buffer_motion_commands;
    assign o_read_cross_axis_command = should_buffer_motion_commands;

    reg should_read_axis_motion_command;
    reg [1:0] axis_no_prepraring_commands;
    wire [1:0] axis_no_pluse_one_prepraring_commands = axis_no_prepraring_commands + 1;

    assign o_read_axis_motion_command = should_read_axis_motion_command;

    always @(posedge i_sys_clock) begin
        if (should_buffer_motion_commands) begin
            should_read_axis_motion_command <= 1;
            axis_no_prepraring_commands <= `AXIS_ONE;
        end else if (i_axis_motion_command_ready) begin
            axis_no_prepraring_commands <= axis_no_prepraring_commands + 1;
            if (axis_no_prepraring_commands == `AXIS_NUMBER) begin
                // do nothing
            end else begin
                should_read_axis_motion_command <= 1;
            end
        end
        if (should_read_axis_motion_command) begin
            should_read_axis_motion_command <= 0;
        end
    end

    reg [7:0] next_command_no;
    reg [31:0] next_motion_time;

    always @(posedge i_sys_clock) begin
        if (i_decoded_cross_axis_command_ready) begin
            next_command_no <= i_decoded_cross_axis_command_no;
            next_motion_time <= i_decoded_cross_axis_motion_time;
        end
    end

    reg [8 * (`MAX_MOTION_COMMAND_SIZE) - 1: 0] next_motion_commands[`AXIS_NUMBER - 1:0];

    always @(posedge i_sys_clock) begin
        if (i_axis_motion_command_ready) begin
            if (axis_no_prepraring_commands == `AXIS_ONE) begin
                next_motion_commands[`AXIS_ONE] <= i_axis_motion_command_bits;
            end else if (axis_no_prepraring_commands == `AXIS_TWO) begin
                next_motion_commands[`AXIS_TWO] <= i_axis_motion_command_bits;
            end else begin
                next_motion_commands[`AXIS_THREE] <= i_axis_motion_command_bits;
            end
        end
    end

    reg [7:0] current_command_no;
    assign o_command_no_under_execution = current_command_no;
    reg [31:0] current_motion_time;

    reg [31:0] time_counter;
    assign o_elapsed_time = time_counter;
    wire [31:0] time_counter_plus_one = time_counter + 1;
    localparam STOP_CALCULATION_OFFSET = 15;
    wire [31:0] time_counter_to_stop_calculation = time_counter + STOP_CALCULATION_OFFSET;

    always @(posedge i_sys_clock) begin
        if ((stage == STAGE_PREPRARE_COMMANDS && time_counter == INITIAL_PREPARATION_TIME)
            || (stage == STAGE_EXECUTION && time_counter_plus_one == current_motion_time)) begin
            current_command_no <= next_command_no;
            current_motion_time <= next_motion_time;
        end
    end

    reg should_start_next_round_calculation;
    reg should_switch_to_next_motion_buffer;
    reg [`AXIS_NUMBER - 1: 0] axis_halted;

    always @(posedge i_sys_clock) begin
        if (should_buffer_motion_commands) begin
            should_buffer_motion_commands <= 0;
        end
        if (should_start_next_round_calculation) begin
            should_start_next_round_calculation <= 0;
        end
        if (should_switch_to_next_motion_buffer) begin
            should_switch_to_next_motion_buffer <= 0;
        end
        if (i_reset) begin
            stage <= STAGE_IDLE;
        end
        if (i_start) begin
            stage <= STAGE_PREPRARE_COMMANDS;
            time_counter <= 0;
            should_buffer_motion_commands <= i_cross_axis_command_buffer_has_next;
            is_next_buffer_valid <= i_cross_axis_command_buffer_has_next;
        end
        if (stage == STAGE_PREPRARE_COMMANDS) begin
            if (time_counter == INITIAL_PREPARATION_TIME) begin
                stage <= STAGE_INITIAL_CALCULATION;
                time_counter <= 0;
                should_start_next_round_calculation <= 1;
                should_switch_to_next_motion_buffer <= 1;
            end else begin
                time_counter <= time_counter_plus_one;
            end
        end else if (stage == STAGE_INITIAL_CALCULATION) begin
            if (time_counter == INITIAL_PREPARATION_TIME) begin
                stage <= STAGE_EXECUTION;
                time_counter <= 0;
                should_start_next_round_calculation <= 1;
                should_buffer_motion_commands <= i_cross_axis_command_buffer_has_next;
                is_next_buffer_valid <= i_cross_axis_command_buffer_has_next;
            end else begin
                time_counter <= time_counter_plus_one;
            end
        end else if (stage == STAGE_EXECUTION) begin
            if (axis_halted == `MASK_ONES) begin
                stage <= STAGE_IDLE;
            end else if (time_counter_plus_one == current_motion_time) begin
                should_buffer_motion_commands <= i_cross_axis_command_buffer_has_next;
                is_next_buffer_valid <= i_cross_axis_command_buffer_has_next;
                time_counter <= 0;
                should_start_next_round_calculation <= 1;
                should_switch_to_next_motion_buffer <= 1;
                if (!is_next_buffer_valid) begin
                    stage <= STAGE_IDLE;
                end
            end else begin
                time_counter <= time_counter_plus_one;
            end
        end
    end

    reg [31:0] axis_position[`AXIS_NUMBER - 1:0];
    reg [`AXIS_NUMBER - 1:0] axis_next_speed_not_determined;
    reg [17:0] axis_count_down[`AXIS_NUMBER - 1: 0];

    reg [`AXIS_NUMBER - 1:0] should_enable_pulse;
    assign o_enable_pulses = should_enable_pulse;

    reg [17:0] count_down_pulse_emmiting[`AXIS_NUMBER - 1:0];

    reg [1:0] axis_no_under_speed_change;
    assign o_axis_no_to_change_speed_for = axis_no_under_speed_change;

    reg [`AXIS_NUMBER - 1: 0] next_calculation_time_overflows;

    reg [31:0] next_calculation_time[`AXIS_NUMBER - 1:0];

    reg [31:0] time_to_add1;
    reg [17:0] time_to_add2;

    wire [31:0] added_time = time_to_add1 + time_to_add2;
    wire next_calculate_time_is_valid = added_time < time_counter;
    wire [31:0] time_exceeded = added_time - current_motion_time;

    reg delayed_addion_signal;

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            axis_position[`AXIS_ONE] <= 0;
            axis_position[`AXIS_TWO] <= 0;
            axis_position[`AXIS_THREE] <= 0;
        end
        if (i_reset || i_start) begin
            axis_next_speed_not_determined <= `MASK_ONES;
            next_calculation_time_overflows <= 0;
        end
        if (should_start_next_round_calculation) begin
            next_calculation_time_overflows <= 0;
        end
        if (should_enable_pulse[`AXIS_ONE]) begin
            should_enable_pulse[`AXIS_ONE] <= 0;
        end
        if (should_enable_pulse[`AXIS_TWO]) begin
            should_enable_pulse[`AXIS_TWO] <= 0;
        end
        if (should_enable_pulse[`AXIS_THREE]) begin
            should_enable_pulse[`AXIS_THREE] <= 0;
        end
        if (stage == STAGE_EXECUTION && !axis_halted[`AXIS_ONE]) begin
            if (count_down_pulse_emmiting[`AXIS_ONE] == 0) begin
                should_enable_pulse[`AXIS_ONE] <= !i_axis_stopped[`AXIS_ONE];
                if (!i_axis_stopped[`AXIS_ONE]) begin
                    axis_position[`AXIS_ONE] <= axis_position[`AXIS_ONE] + 1;
                end
                count_down_pulse_emmiting[`AXIS_ONE] <= axis_count_down[`AXIS_ONE];
                axis_next_speed_not_determined[`AXIS_ONE] <= 1;
            end else begin
                count_down_pulse_emmiting[`AXIS_ONE] <= count_down_pulse_emmiting[`AXIS_ONE] - 1;
            end
        end
        if (stage == STAGE_EXECUTION && !axis_halted[`AXIS_TWO]) begin
            if (count_down_pulse_emmiting[`AXIS_TWO] == 0) begin
                should_enable_pulse[`AXIS_TWO] <= !i_axis_stopped[`AXIS_TWO];
                if (!i_axis_stopped[`AXIS_TWO]) begin
                    axis_position[`AXIS_TWO] <= axis_position[`AXIS_TWO] + 1;
                end
                count_down_pulse_emmiting[`AXIS_TWO] <= axis_count_down[`AXIS_TWO];
                axis_next_speed_not_determined[`AXIS_TWO] <= 1;
            end else begin
                count_down_pulse_emmiting[`AXIS_TWO] <= count_down_pulse_emmiting[`AXIS_TWO] - 1;
            end
        end
        if (stage == STAGE_EXECUTION && !axis_halted[`AXIS_THREE]) begin
            if (count_down_pulse_emmiting[`AXIS_THREE] == 0) begin
                should_enable_pulse[`AXIS_THREE] <= !i_axis_stopped[`AXIS_THREE];
                if (!i_axis_stopped[`AXIS_THREE]) begin
                    axis_position[`AXIS_THREE] <= axis_position[`AXIS_THREE] + 1;
                end
                count_down_pulse_emmiting[`AXIS_THREE] <= axis_count_down[`AXIS_THREE];
                axis_next_speed_not_determined[`AXIS_THREE] <= 1;
            end else begin
                count_down_pulse_emmiting[`AXIS_THREE] <= count_down_pulse_emmiting[`AXIS_THREE] - 1;
            end
        end

        delayed_addion_signal <= i_speed_changed;
        if (i_speed_changed) begin
            time_to_add2 <= i_reciprocal_of_speed;
            if (axis_no_under_speed_change == `AXIS_ONE) begin
                axis_next_speed_not_determined[`AXIS_ONE] <= 0;
                axis_count_down[`AXIS_ONE] <= i_reciprocal_of_speed;
                time_to_add1 <= next_calculation_time[`AXIS_ONE];
            end else if (axis_no_under_speed_change == `AXIS_TWO) begin
                axis_next_speed_not_determined[`AXIS_TWO] <= 0;
                axis_count_down[`AXIS_TWO] <= i_reciprocal_of_speed;
                time_to_add1 <= next_calculation_time[`AXIS_TWO];
            end else if (axis_no_under_speed_change == `AXIS_THREE) begin
                axis_next_speed_not_determined[`AXIS_THREE] <= 0;
                axis_count_down[`AXIS_THREE] <= i_reciprocal_of_speed;
                time_to_add1 <= next_calculation_time[`AXIS_THREE];
            end
        end
        if (delayed_addion_signal)  begin
            if (axis_no_under_speed_change == `AXIS_ONE) begin
                next_calculation_time_overflows[`AXIS_ONE] <= !next_calculate_time_is_valid;
                next_calculation_time[`AXIS_ONE] <= next_calculate_time_is_valid ? added_time : time_exceeded;
            end else if (axis_no_under_speed_change == `AXIS_TWO) begin
                next_calculation_time_overflows[`AXIS_TWO] <= !next_calculate_time_is_valid;
                next_calculation_time[`AXIS_TWO] <= next_calculate_time_is_valid ? added_time : time_exceeded;
            end else if (axis_no_under_speed_change == `AXIS_THREE) begin
                next_calculation_time_overflows[`AXIS_THREE] <= !next_calculate_time_is_valid;
                next_calculation_time[`AXIS_THREE] <= next_calculate_time_is_valid ? added_time : time_exceeded;
            end
        end
    end

    reg should_calculate;
    assign o_calculate = should_calculate;

    reg time_overflows;
    assign o_calculate_time_overflows = time_overflows;
    reg [31:0] time_to_calculate;
    assign o_cacluate_time = time_to_calculate;

    reg [8 * (`MAX_MOTION_COMMAND_SIZE) - 1: 0] current_motion_commands[`AXIS_NUMBER - 1:0];
    assign o_calculate_motion_command = current_motion_commands[0];

    reg [`AXIS_NUMBER - 1: 0] axis_stopping;

    reg [1:0] axis_no_under_calculation;
    wire [1:0] axis_no_under_calculation_plus_one = axis_no_under_calculation + 1;

    reg should_skip_to_next_axis;

    localparam CALCULATION_STAGE_PREPARATION = 0;
    localparam CALCULATION_STAGE_CALCULATION = 1;
    localparam CALCULATION_STAGE_SPEED_DETERMINATION = 2;
    reg [1:0] calculation_stage;

    localparam SPEED_INCREASE = 1;
    localparam SPEED_DECREASE = 0;
    reg speed_change;

    reg should_change_speed;
    assign o_should_change_speed = should_change_speed;

    assign o_should_increase_speed = speed_change;

    reg [35:0] current_position;
    wire [35:0] next_position = current_position + 1;
    reg [35:0] calculated_position;
    reg cancel_calculation;

    always @(posedge i_sys_clock) begin
        if (i_start) begin
            axis_stopping <= 0;
            axis_halted <= 0;
            cancel_calculation <= 1;
        end
        if (should_calculate) begin
            should_calculate <= 0;
        end
        if (should_change_speed) begin
            should_change_speed <= 0;
        end
        if (should_skip_to_next_axis) begin
            should_skip_to_next_axis <= 0;
        end
        if (should_start_next_round_calculation) begin
            cancel_calculation <= 0;
            axis_no_under_calculation <= `AXIS_ONE;
            calculation_stage <= CALCULATION_STAGE_PREPARATION;
            time_overflows <= 0;
            time_to_calculate <= next_calculation_time[`AXIS_ONE];
        end
        if (should_switch_to_next_motion_buffer) begin
            current_motion_commands[`AXIS_ONE] <= next_motion_commands[`AXIS_ONE];
            current_motion_commands[`AXIS_TWO] <= next_motion_commands[`AXIS_TWO];
            current_motion_commands[`AXIS_THREE] <= next_motion_commands[`AXIS_THREE];
        end else if (should_skip_to_next_axis || calculation_stage == CALCULATION_STAGE_SPEED_DETERMINATION) begin
            current_motion_commands[0] <= current_motion_commands[1];
            current_motion_commands[1] <= current_motion_commands[2];
            current_motion_commands[2] <= current_motion_commands[0];
            if (axis_no_under_calculation == `AXIS_ONE) begin
                time_overflows <= next_calculation_time_overflows[`AXIS_TWO];
                time_to_calculate <= next_calculation_time[`AXIS_TWO];
            end else if (axis_no_under_calculation == `AXIS_TWO) begin
                time_overflows <= next_calculation_time_overflows[`AXIS_THREE];
                time_to_calculate <= next_calculation_time[`AXIS_THREE];
            end else begin
                time_overflows <= next_calculation_time_overflows[`AXIS_ONE];
                time_to_calculate <= next_calculation_time[`AXIS_ONE];
            end
        end
        if (stage == STAGE_INITIAL_CALCULATION || stage == STAGE_EXECUTION) begin
            if (time_counter_to_stop_calculation == current_motion_time) begin
                cancel_calculation <= 1;
            end
            if (!cancel_calculation) begin
                if (should_skip_to_next_axis || calculation_stage == CALCULATION_STAGE_SPEED_DETERMINATION) begin
                    if (axis_no_under_calculation_plus_one == `AXIS_NUMBER) begin
                        axis_no_under_calculation <= `AXIS_ONE;
                        cancel_calculation <= stage == STAGE_INITIAL_CALCULATION;
                    end else begin
                        axis_no_under_calculation <= axis_no_under_calculation_plus_one;
                    end
                end
                if (calculation_stage == CALCULATION_STAGE_PREPARATION) begin
                    calculation_stage <= CALCULATION_STAGE_CALCULATION;
                    if (axis_no_under_calculation == `AXIS_ONE) begin
                        current_position <= axis_position[`AXIS_ONE];
                    end else if (axis_no_under_calculation == `AXIS_TWO) begin
                        current_position <= axis_position[`AXIS_TWO];
                    end else begin
                        current_position <= axis_position[`AXIS_THREE];
                    end
                    if ((axis_no_under_calculation == `AXIS_ONE && (!axis_next_speed_not_determined[`AXIS_ONE] || axis_halted[`AXIS_ONE]))
                        || (axis_no_under_calculation == `AXIS_TWO && (!axis_next_speed_not_determined[`AXIS_TWO] || axis_halted[`AXIS_TWO]))
                        || (axis_no_under_calculation == `AXIS_THREE && (!axis_next_speed_not_determined[`AXIS_THREE] || axis_halted[`AXIS_THREE]))) begin
                        should_skip_to_next_axis <= 1;
                        should_calculate <= 0;
                    end else begin
                        if ((axis_no_under_calculation == `AXIS_ONE && (axis_stopping[`AXIS_ONE] || i_axis_limit_triggered[`AXIS_ONE]))
                            || (axis_no_under_calculation == `AXIS_TWO && (axis_stopping[`AXIS_TWO] || i_axis_limit_triggered[`AXIS_TWO]))
                            || (axis_no_under_calculation == `AXIS_THREE && (axis_stopping[`AXIS_THREE] || i_axis_limit_triggered[`AXIS_THREE]))) begin
                            should_skip_to_next_axis <= 1;
                            should_calculate <= 0;
                            should_change_speed <= 1;
                            axis_no_under_speed_change <= axis_no_under_calculation;
                            speed_change <= SPEED_DECREASE;
                        end else begin
                            should_skip_to_next_axis <= 0;
                            should_calculate <= 1;
                        end
                    end
                end else if (calculation_stage == CALCULATION_STAGE_CALCULATION) begin
                    if (should_skip_to_next_axis) begin
                        calculation_stage <= CALCULATION_STAGE_PREPARATION;
                    end else if (i_calculated) begin
                        calculated_position <= i_calculated_bits[35:0];
                        calculation_stage <= CALCULATION_STAGE_SPEED_DETERMINATION;
                    end
                end else if (calculation_stage == CALCULATION_STAGE_SPEED_DETERMINATION) begin
                    calculation_stage <= CALCULATION_STAGE_PREPARATION;
                    if (next_position == calculated_position) begin
                        if ((axis_no_under_calculation == `AXIS_ONE && i_axis_stopped[`AXIS_ONE])
                            || (axis_no_under_calculation == `AXIS_TWO && i_axis_stopped[`AXIS_TWO])
                            || (axis_no_under_calculation == `AXIS_THREE && i_axis_stopped[`AXIS_THREE])) begin
                            should_change_speed <= 1;
                            speed_change <= SPEED_INCREASE;
                        end else begin
                            should_change_speed <= 0;
                        end
                    end else begin
                        axis_no_under_speed_change <= axis_no_under_calculation;
                        should_change_speed <= 1;
                        if (next_position < calculated_position) begin
                            speed_change <= SPEED_INCREASE;
                        end else begin
                            speed_change <= SPEED_DECREASE;
                        end
                    end
                end
            end
        end
    end
endmodule