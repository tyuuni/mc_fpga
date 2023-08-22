`include "./include/config.vh"

module Direction_Controller_V1_1 (
    input i_sys_clock,
    input i_polarity_config,
    inout [`AXIS_NUMBER - 1:0] i_polarity_config_axis_mask,
    input i_polarity_config_positive_direction_voltage_polarity,
    input i_set_direction,
    input [`AXIS_NUMBER - 1:0] i_direction_mask,
    input [`AXIS_NUMBER - 1:0] i_reverse_direction,

    output [`AXIS_NUMBER - 1:0] o_directions,
    output [`AXIS_NUMBER - 1:0] o_dir_pulse
);

    reg [`AXIS_NUMBER - 1:0] positive_directions_polarity;

    always @(posedge i_sys_clock) begin
        if (i_polarity_config) begin
            if (i_polarity_config_axis_mask[`AXIS_ONE]) begin
                positive_directions_polarity[`AXIS_ONE] <= i_polarity_config_positive_direction_voltage_polarity;
            end
            if (i_polarity_config_axis_mask[`AXIS_TWO]) begin
                positive_directions_polarity[`AXIS_TWO] <= i_polarity_config_positive_direction_voltage_polarity;
            end
            if (i_polarity_config_axis_mask[`AXIS_THREE]) begin
                positive_directions_polarity[`AXIS_THREE] <= i_polarity_config_positive_direction_voltage_polarity;
            end
            if (i_polarity_config_axis_mask[`AXIS_FOUR]) begin
                positive_directions_polarity[`AXIS_FOUR] <= i_polarity_config_positive_direction_voltage_polarity;
            end
            if (i_polarity_config_axis_mask[`AXIS_FIVE]) begin
                positive_directions_polarity[`AXIS_FIVE] <= i_polarity_config_positive_direction_voltage_polarity;
            end
        end
    end

    reg [`AXIS_NUMBER - 1:0] directions;
    assign o_directions = directions;

    assign o_dir_pulse = {
        directions[`AXIS_FIVE] ? positive_directions_polarity[`AXIS_FIVE] : ~positive_directions_polarity[`AXIS_FIVE],
        directions[`AXIS_FOUR] ? positive_directions_polarity[`AXIS_FOUR] : ~positive_directions_polarity[`AXIS_FOUR],
        directions[`AXIS_THREE] ? positive_directions_polarity[`AXIS_THREE] : ~positive_directions_polarity[`AXIS_THREE],
        directions[`AXIS_TWO] ? positive_directions_polarity[`AXIS_TWO] : ~positive_directions_polarity[`AXIS_TWO],
        directions[`AXIS_ONE] ? positive_directions_polarity[`AXIS_ONE] : ~positive_directions_polarity[`AXIS_ONE]
    };

    always @(posedge i_sys_clock) begin
        if (i_set_direction) begin
            directions <= i_direction_mask;
        end
        if (i_reverse_direction[`AXIS_ONE]) begin
            directions[`AXIS_ONE] <= !directions[`AXIS_ONE];
        end
        if (i_reverse_direction[`AXIS_TWO]) begin
            directions[`AXIS_TWO] <= !directions[`AXIS_TWO];
        end
        if (i_reverse_direction[`AXIS_THREE]) begin
            directions[`AXIS_THREE] <= !directions[`AXIS_THREE];
        end
        if (i_reverse_direction[`AXIS_FOUR]) begin
            directions[`AXIS_FOUR] <= !directions[`AXIS_FOUR];
        end
        if (i_reverse_direction[`AXIS_FIVE]) begin
            directions[`AXIS_FIVE] <= !directions[`AXIS_FIVE];
        end
    end
endmodule
