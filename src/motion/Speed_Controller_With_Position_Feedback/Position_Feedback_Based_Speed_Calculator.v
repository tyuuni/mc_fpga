`include "../../include/config.vh"

module Position_Feedback_Based_Speed_Calculator (
    input i_sys_clock,

    input [17:0] i_reciprocal_of_speed,

    input i_moving_in_positive_direction,
    input i_stopped,
    input i_able_to_stop,
    input i_diff_in_positive_direction,
    input [`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT - 1:0] i_diff_value,
    input [15:0] i_time_left,

    input i_initial_sampling,
    input i_start_tracing,

    input i_switch_to_next,

    output [1:0] o_next_operation,

    input d_initial,
    input [2:0] d_initial_stage,
    output [2:0] d_stage,
    output [4:0] d_stage_counter,
    output d_next_determined
);

    localparam STAGE_IDLE = 0;
    localparam STAGE_INITIAL = 1;
    localparam STAGE_DETERMINATION_FOR_MOVE_OR_STAY = 2;
    localparam STAGE_CALCULATE_NEXT_SPEED_LEVEL = 4;
    localparam STAGE_WAIT_FOR_PULSE = 5;
    reg [2:0] stage;

    reg [4:0] stage_counter;

    wire counter_equaling_1 = stage_counter[0];
    wire counter_equaling_2 = stage_counter[1];
    wire counter_equaling_16 = stage_counter[4];

    always @(posedge i_sys_clock) begin
        if (i_initial_sampling) begin
            stage_counter <= 0;
        end else if (stage == STAGE_INITIAL && counter_equaling_1) begin
            stage_counter <= 0;
        end else if (stage == STAGE_DETERMINATION_FOR_MOVE_OR_STAY && counter_equaling_1) begin
            stage_counter <= 0;
        end else if (stage == STAGE_WAIT_FOR_PULSE && i_switch_to_next) begin
            stage_counter <= 0;
        end else begin
            stage_counter <= stage_counter + 1;
        end

        if (d_initial) begin
            stage_counter <= 0;
        end
    end

    reg next_determined;

    always @(posedge i_sys_clock) begin
        if (i_initial_sampling) begin
            stage <= STAGE_INITIAL;
        end
        case (stage)
            STAGE_INITIAL: begin
                if (counter_equaling_1) begin
                    stage <= STAGE_DETERMINATION_FOR_MOVE_OR_STAY;
                end
            end
            STAGE_DETERMINATION_FOR_MOVE_OR_STAY: begin
                if (counter_equaling_1) begin
                    if (next_determined) begin
                        stage <= STAGE_WAIT_FOR_PULSE;
                    end else begin
                        stage <= STAGE_CALCULATE_NEXT_SPEED_LEVEL;
                    end
                end
            end
            STAGE_CALCULATE_NEXT_SPEED_LEVEL: begin
                if (counter_equaling_16) begin
                    stage <= STAGE_WAIT_FOR_PULSE;
                end
            end
            STAGE_WAIT_FOR_PULSE: begin
                if (i_switch_to_next) begin
                    stage <= STAGE_DETERMINATION_FOR_MOVE_OR_STAY;
                end
            end
        endcase

        if (d_initial) begin
            stage <= d_initial_stage;
        end
    end

    reg calculate_product;
    wire [`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT - 1 + 17:0] product;
    wire [`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT - 1 + 17:0] productp1;

    Multiply_Simulated #(
        .M(18),
        .N(`TRACING_AXIS_POSITION_FEEDBACK_SIGN_BIT)
    ) multiply_simulator (
        .i_sys_clock(i_sys_clock),
        .i_input_ready(calculate_product),
        .i_multiplicand(reg_next_interval),
        .i_multiplier(diff_absolute),
        .o_product(product),
        .o_product_plus_multiplicand(productp1)
    );

    localparam OPERATION_STOP = 0;
    localparam OPERATION_INCREASE_SPEED = 1;
    localparam OPERATION_DECREASE_SPEED = 2;
    localparam OPERATION_KEEP_SPEED = 3;
    reg [1:0] next_operation;

    assign o_next_operation = next_operation;

    always @(posedge i_sys_clock) begin
        if (calculate_product) begin
            calculate_product <= 0;
        end
        if (stage == STAGE_CALCULATE_NEXT_SPEED_LEVEL && stage_counter == 0) begin
            calculate_product <= 1;
        end
    end

    always @(posedge i_sys_clock) begin
        if (stage == STAGE_DETERMINATION_FOR_MOVE_OR_STAY) begin
            if (i_diff_value == 0) begin
                next_determined <= 1;
                if (i_able_to_stop) begin
                    next_operation <= OPERATION_STOP;
                end else begin
                    next_operation <= OPERATION_DECREASE_SPEED;
                end
            end else begin
                if (i_moving_in_positive_direction == i_diff_in_positive_direction) begin
                    if (i_stopped) begin
                        next_determined <= 1;
                        next_operation  <= OPERATION_INCREASE_SPEED;
                    end else begin
                        next_determined <= 0;
                    end
                end else begin
                    next_determined <= 1;
                    if (i_able_to_stop) begin
                        next_operation <= OPERATION_STOP;
                    end else begin
                        next_operation <= OPERATION_DECREASE_SPEED;
                    end
                end
            end
        end
        if (stage == STAGE_CALCULATE_NEXT_SPEED_LEVEL) begin
            if (counter_equaling_16) begin
                if (product > i_time_left) begin
                    next_operation <= OPERATION_DECREASE_SPEED;
                end else if (productp1 < i_time_left) begin
                    next_operation <= OPERATION_INCREASE_SPEED;
                end else begin
                    next_operation <= OPERATION_KEEP_SPEED;
                end
            end
        end
    end

    assign d_stage = stage;
    assign d_stage_counter = stage_counter;
    assign d_next_determined = next_determined;
endmodule
