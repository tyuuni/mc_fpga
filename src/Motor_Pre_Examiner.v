
/**
  上层需保证:
  1. i_config_length_at_max_speed * i_config_pulse_width <= i_config_period
  2. i_config_acceleration | i_config_length_at_max_speed 且 i_config_deceleration | i_config_length_at_max_speed
*/

module Motor_Pre_Examiner (
    input i_config_clock,
    input i_config_ppi_data_ready,
    input [31:0] i_config_period,
    input [15:0] i_config_pulse_width,

    input i_config_velocity_ready,
    input [15:0] i_config_max_speed,
    input [7:0] i_config_acceleration,
    input [7:0] i_config_deceleration,

    input i_config_length_ready,
    input i_config_in_positive_direction,
    input [31:0] i_config_length_at_max_speed,

    input i_sys_clock,
    input i_start,
    input i_stop,

    output [31:0] o_position,
    output [15:0] o_speed,
    output o_enable_pulse_output,
    output o_in_positive_direction,

    output [31:0] d_period,
    output [15:0] d_max_speed,
    output [7:0] d_acceleration,
    output [7:0] d_deceleration,
    output [31:0] d_length_at_max_speed,
    output [1:0] d_state,
    output [31:0] d_period_counter,
    output [31:0] d_moved_length_at_max_speed
);
    // 配置
    reg [31:0] period;
    assign d_period = period;

    reg [15:0] max_speed;

    assign d_max_speed = max_speed;

    reg [7:0] acceleration;
    reg [7:0] deceleration;

    assign d_acceleration = acceleration;
    assign d_deceleration = deceleration;

    reg in_positive_direction;
    reg [31:0] length_at_max_speed;

    assign o_in_positive_direction = in_positive_direction;
    assign d_length_at_max_speed = length_at_max_speed;

    initial begin
        period <= 0;
    end

    always @(posedge i_config_clock) begin
        if (i_config_ppi_data_ready) begin
            period <= i_config_period;
        end
        if (i_config_velocity_ready) begin
            max_speed <= i_config_max_speed;
            acceleration <= i_config_acceleration;
            deceleration <= i_config_deceleration;
        end
        if (i_config_length_ready) begin
            in_positive_direction <= i_config_in_positive_direction;
            length_at_max_speed <= i_config_length_at_max_speed;
        end
    end

    localparam IDLE_STATE = 2'b0;
    localparam UNDER_ACCELERATION_STATE = 2'b01;
    localparam UNDER_UNIFORM_MOTION_STATE = 2'b10;
    localparam UNDER_DECELERATION_STATE = 2'b11;

    reg [1:0] state;
    reg [31:0] period_counter;
    reg [31:0] position;
    reg [31:0] moved_length_at_max_speed;
    reg [15:0] speed;

    assign d_state = state;
    assign d_period_counter = period_counter;
    assign o_position = position;
    assign o_speed = speed;
    assign o_enable_pulse_output = state != IDLE_STATE && period_counter == 16'd0;
    assign d_moved_length_at_max_speed = moved_length_at_max_speed;

    wire [15:0] next_speed = speed + {8'd0, acceleration};
    wire [31:0] next_period_counter = period_counter + 1;
    wire [31:0] next_moved_length_at_max_speed = moved_length_at_max_speed + speed;

    initial begin
        state <= IDLE_STATE;
    end

    always @(posedge i_sys_clock) begin
        if (i_start) begin
            state <= UNDER_ACCELERATION_STATE;
            period_counter <= 32'd0;
            position <= 32'd0;
            moved_length_at_max_speed <= 32'd0;
            speed <= {8'd0, acceleration};
        end else if (i_stop) begin
            if (state != IDLE_STATE) begin
                state <= UNDER_DECELERATION_STATE;
            end
        end else begin
            if (state != IDLE_STATE) begin
                if (next_period_counter == period) begin
                    period_counter <= 32'd0;
                    position <= position + speed;
                    case (state)
                        UNDER_ACCELERATION_STATE: begin
                            if (next_speed >= max_speed) begin
                                speed <= max_speed;
                                state <= UNDER_UNIFORM_MOTION_STATE;
                            end else begin
                                speed <= next_speed;
                            end
                        end
                        UNDER_UNIFORM_MOTION_STATE: begin
                            moved_length_at_max_speed <= next_moved_length_at_max_speed;
                            if (next_moved_length_at_max_speed >= length_at_max_speed) begin
                                state <= UNDER_DECELERATION_STATE;
                                speed <= speed - deceleration;
                            end
                        end
                        UNDER_DECELERATION_STATE: begin
                            if (speed >= deceleration) begin
                                speed <= speed - deceleration;
                            end else begin
                                speed <= 0;
                                state <= IDLE_STATE;
                            end
                        end
                    endcase
                end else begin
                    period_counter <= next_period_counter;
                end
            end
        end
    end

endmodule
