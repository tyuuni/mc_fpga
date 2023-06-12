`include "./include/config.vh"

module Speed_Controller_V1_1 (
    input i_sys_clock,

    input i_reset,
    input i_start,

    input i_save_speed,
    input [1:0] i_save_axis_no,
    input [8:0] i_speed_level,
    input [17:0] i_reciprocal_of_speed,

    input i_cancel_change,
    input i_change_speed,
    input [1:0] i_change_axis_no,
    input i_increase_or_decrease,

    output o_speed_changed,
    output o_should_stop,
    output [17:0] o_reciprocal_of_speed,

    output [`AXIS_NUMBER - 1:0] o_axis_stopped,

    output [8:0] o_axis1_speed_level,
    output [8:0] o_axis2_speed_level,
    output [8:0] o_axis3_speed_level
);
    reg [`AXIS_NUMBER - 1:0] write_enable;
    reg [8:0] speed_level_to_write;
    reg [17:0] reciprocal_of_speed_to_write;

    always @(posedge i_sys_clock) begin
        write_enable[`AXIS_ONE] <= i_save_speed && i_save_axis_no == `AXIS_ONE;
        write_enable[`AXIS_TWO] <= i_save_speed && i_save_axis_no == `AXIS_TWO;
        write_enable[`AXIS_THREE] <= i_save_speed && i_save_axis_no == `AXIS_THREE;
        if (i_save_speed) begin
            speed_level_to_write <= i_speed_level;
            reciprocal_of_speed_to_write <= i_reciprocal_of_speed;
        end
    end

    reg [8:0] speed_levels[`AXIS_NUMBER - 1:0];

    assign o_axis1_speed_level = speed_levels[`AXIS_ONE];
    assign o_axis2_speed_level = speed_levels[`AXIS_TWO];
    assign o_axis3_speed_level = speed_levels[`AXIS_THREE];

    wire [8:0] speed_level1_plus_1 = speed_levels[`AXIS_ONE] + 1;
    wire [8:0] speed_level2_plus_1 = speed_levels[`AXIS_TWO] + 1;
    wire [8:0] speed_level3_plus_1 = speed_levels[`AXIS_THREE] + 1;

    wire [8:0] speed_level1_minus_1 = speed_levels[`AXIS_ONE] - 1;
    wire [8:0] speed_level2_minus_1 = speed_levels[`AXIS_TWO] - 1;
    wire [8:0] speed_level3_minus_1 = speed_levels[`AXIS_THREE] - 1;

    reg [8:0] speed_level_to_read;
    reg [17:0] read_reciprocal_of_speed;
    assign o_reciprocal_of_speed = read_reciprocal_of_speed;

    // output at the 2nd clock after i_change_speed
    reg delay1;
    reg output_enable;
    reg [1:0] axis_no_to_change;
    reg should_stop;
    reg should_stop_delayed;
    assign o_should_stop = should_stop_delayed;
    assign o_speed_changed = output_enable;

    wire [17:0] axis1_reciprocal_of_speed;
    wire [17:0] axis2_reciprocal_of_speed;
    wire [17:0] axis3_reciprocal_of_speed;

    localparam MAX_SPEED_LEVEL = 9'b111111111;
    localparam MIN_SPEED_LEVEL = 0;

    reg [`AXIS_NUMBER - 1:0] axis_stopped;
    assign o_axis_stopped = axis_stopped;

    always @(posedge i_sys_clock) begin
        delay1 <= i_change_speed;
        output_enable <= delay1;
        should_stop_delayed <= should_stop;
        if (i_start || i_reset) begin
            axis_stopped <= `MASK_ONES;
            speed_levels[`AXIS_ONE] <= 0;
            speed_levels[`AXIS_TWO] <= 0;
            speed_levels[`AXIS_THREE] <= 0;
        end
        if (i_change_speed) begin
            axis_no_to_change <= i_change_axis_no;
            if (i_change_axis_no == `AXIS_ONE) begin
                if (i_increase_or_decrease) begin
                    should_stop <= 0;
                    axis_stopped[`AXIS_ONE] <= 0;
                    if (speed_levels[`AXIS_ONE] == MAX_SPEED_LEVEL) begin
                        speed_level_to_read <= MAX_SPEED_LEVEL;
                    end else begin
                        if (axis_stopped[`AXIS_ONE]) begin
                            axis_stopped[`AXIS_ONE] <= 0;
                            speed_level_to_read <= MIN_SPEED_LEVEL;
                        end else begin
                            speed_levels[`AXIS_ONE] <= speed_level1_plus_1;
                            speed_level_to_read <= speed_level1_plus_1;
                        end
                    end
                end else begin
                    if (speed_levels[`AXIS_ONE] == MIN_SPEED_LEVEL) begin
                        speed_level_to_read <= MIN_SPEED_LEVEL;
                        should_stop <= 1;
                        axis_stopped[`AXIS_ONE] <= 1;
                    end else begin
                        should_stop <= 0;
                        speed_levels[`AXIS_ONE] <= speed_level1_minus_1;
                        speed_level_to_read <= speed_level1_minus_1;
                    end
                end
            end else if (i_change_axis_no == `AXIS_TWO) begin
                if (i_increase_or_decrease) begin
                    should_stop <= 0;
                    axis_stopped[`AXIS_TWO] <= 0;
                    if (speed_levels[`AXIS_TWO] == MAX_SPEED_LEVEL) begin
                        speed_level_to_read <= MAX_SPEED_LEVEL;
                    end else begin
                        if (axis_stopped[`AXIS_TWO]) begin
                            axis_stopped[`AXIS_TWO] <= 0;
                            speed_level_to_read <= MIN_SPEED_LEVEL;
                        end else begin
                            speed_levels[`AXIS_TWO] <= speed_level2_plus_1;
                            speed_level_to_read <= speed_level2_plus_1;
                        end
                    end
                end else begin
                    if (speed_levels[`AXIS_TWO] == MIN_SPEED_LEVEL) begin
                        speed_level_to_read <= MIN_SPEED_LEVEL;
                        should_stop <= 1;
                        axis_stopped[`AXIS_TWO] <= 1;
                    end else begin
                        should_stop <= 0;
                        speed_levels[`AXIS_TWO] <= speed_level2_minus_1;
                        speed_level_to_read <= speed_level2_minus_1;
                    end
                end
            end else begin
                if (i_increase_or_decrease) begin
                    should_stop <= 0;
                    axis_stopped[`AXIS_THREE] <= 0;
                    if (speed_levels[`AXIS_THREE] == MAX_SPEED_LEVEL) begin
                        speed_level_to_read <= MAX_SPEED_LEVEL;
                    end else begin
                        if (axis_stopped[`AXIS_THREE]) begin
                            axis_stopped[`AXIS_THREE] <= 0;
                            speed_level_to_read <= MIN_SPEED_LEVEL;
                        end else begin
                            speed_levels[`AXIS_THREE] <= speed_level3_plus_1;
                            speed_level_to_read <= speed_level3_plus_1;
                        end
                    end
                end else begin
                    if (speed_levels[`AXIS_THREE] == MIN_SPEED_LEVEL) begin
                        speed_level_to_read <= MIN_SPEED_LEVEL;
                        should_stop <= 1;
                        axis_stopped[`AXIS_THREE] <= 1;
                    end else begin
                        should_stop <= 0;
                        speed_levels[`AXIS_THREE] <= speed_level3_minus_1;
                        speed_level_to_read <= speed_level3_minus_1;
                    end
                end
            end
        end
        if (delay1) begin
            if (axis_no_to_change == `AXIS_ONE) begin
                read_reciprocal_of_speed <= axis1_reciprocal_of_speed;
            end else if (axis_no_to_change == `AXIS_TWO) begin
                read_reciprocal_of_speed <= axis2_reciprocal_of_speed;
            end else begin
                read_reciprocal_of_speed <= axis3_reciprocal_of_speed;
            end
        end
    end

    Pulse_Intervals_V1_1 axis1_pulse_intervals (
        .WrClock(i_sys_clock),
        .WrClockEn(1'b1),
        .WE(write_enable[`AXIS_ONE]),
        .WrAddress(speed_level_to_write),
        .Data(reciprocal_of_speed_to_write),
        .RdClock(i_sys_clock),
        .RdAddress(speed_level_to_read),
        .RdClockEn(1'b1),
        .Reset(1'b0),
        .Q(axis1_reciprocal_of_speed));

    Pulse_Intervals_V1_1 axis2_pulse_intervals (
        .WrClock(i_sys_clock),
        .WrClockEn(1'b1),
        .WE(write_enable[`AXIS_TWO]),
        .WrAddress(speed_level_to_write),
        .Data(reciprocal_of_speed_to_write),
        .RdClock(i_sys_clock),
        .RdAddress(speed_level_to_read),
        .RdClockEn(1'b1),
        .Reset(1'b0),
        .Q(axis2_reciprocal_of_speed));

    Pulse_Intervals_V1_1 axis3_pulse_intervals (
        .WrClock(i_sys_clock),
        .WrClockEn(1'b1),
        .WE(write_enable[`AXIS_THREE]),
        .WrAddress(speed_level_to_write),
        .Data(reciprocal_of_speed_to_write),
        .RdClock(i_sys_clock),
        .RdAddress(speed_level_to_read),
        .RdClockEn(1'b1),
        .Reset(1'b0),
        .Q(axis3_reciprocal_of_speed));


endmodule
