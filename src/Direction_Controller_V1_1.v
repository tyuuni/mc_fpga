`include "./include/config.vh"

module Direction_Controller_V1_1 (
    input i_sys_clock,
    input i_polarity_config,
    inout [`AXIS_NUMBER - 1:0] i_polarity_config_axis_mask,
    input i_polarity_config_positive_direction_voltage_polarity,
    input i_set_direction,
    input [`AXIS_NUMBER - 1:0] i_direction_mask,
    input [`AXIS_NUMBER - 1:0] i_reverse_direction,

    output [`AXIS_NUMBER - 1:0] o_in_positive_directions,
    output [`AXIS_NUMBER - 1:0] o_dir_pulse
);

    reg [`AXIS_NUMBER - 1:0] positive_directions_polarity;

    always @(posedge i_sys_clock) begin
        if (i_polarity_config) begin
            if (i_polarity_config_axis_mask[`AXIS_ONE]) begin
                positive_directions_polarity[`AXIS_ONE] <= i_polarity_config_positive_direction_voltage_polarity;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_polarity_config) begin
            if (i_polarity_config_axis_mask[`AXIS_TWO]) begin
                positive_directions_polarity[`AXIS_TWO] <= i_polarity_config_positive_direction_voltage_polarity;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_polarity_config) begin
            if (i_polarity_config_axis_mask[`AXIS_THREE]) begin
                positive_directions_polarity[`AXIS_THREE] <= i_polarity_config_positive_direction_voltage_polarity;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_polarity_config) begin
            if (i_polarity_config_axis_mask[`AXIS_FOUR]) begin
                positive_directions_polarity[`AXIS_FOUR] <= i_polarity_config_positive_direction_voltage_polarity;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_polarity_config) begin
            if (i_polarity_config_axis_mask[`AXIS_FIVE]) begin
                positive_directions_polarity[`AXIS_FIVE] <= i_polarity_config_positive_direction_voltage_polarity;
            end
        end
    end

    reg [`AXIS_NUMBER - 1:0] in_positive_directions;
    assign o_in_positive_directions = in_positive_directions;

    always @(posedge i_sys_clock) begin
        if (i_set_direction) begin
            in_positive_directions[`AXIS_ONE] <= i_direction_mask[`AXIS_ONE];
        end
        if (i_reverse_direction[`AXIS_ONE]) begin
            in_positive_directions[`AXIS_ONE] <= !in_positive_directions[`AXIS_ONE];
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_set_direction) begin
            in_positive_directions[`AXIS_TWO] <= i_direction_mask[`AXIS_TWO];
        end
        if (i_reverse_direction[`AXIS_TWO]) begin
            in_positive_directions[`AXIS_TWO] <= !in_positive_directions[`AXIS_TWO];
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_set_direction) begin
            in_positive_directions[`AXIS_THREE] <= i_direction_mask[`AXIS_THREE];
        end
        if (i_reverse_direction[`AXIS_THREE]) begin
            in_positive_directions[`AXIS_THREE] <= !in_positive_directions[`AXIS_THREE];
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_set_direction) begin
            in_positive_directions[`AXIS_FOUR] <= i_direction_mask[`AXIS_FOUR];
        end
        if (i_reverse_direction[`AXIS_FOUR]) begin
            in_positive_directions[`AXIS_FOUR] <= !in_positive_directions[`AXIS_FOUR];
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_set_direction) begin
            in_positive_directions[`AXIS_FIVE] <= i_direction_mask[`AXIS_FIVE];
        end
        if (i_reverse_direction[`AXIS_FIVE]) begin
            in_positive_directions[`AXIS_FIVE] <= !in_positive_directions[`AXIS_FIVE];
        end
    end

    assign o_dir_pulse = {
        in_positive_directions[`AXIS_FIVE] ? positive_directions_polarity[`AXIS_FIVE] : ~positive_directions_polarity[`AXIS_FIVE],
        in_positive_directions[`AXIS_FOUR] ? positive_directions_polarity[`AXIS_FOUR] : ~positive_directions_polarity[`AXIS_FOUR],
        in_positive_directions[`AXIS_THREE] ? positive_directions_polarity[`AXIS_THREE] : ~positive_directions_polarity[`AXIS_THREE],
        in_positive_directions[`AXIS_TWO] ? positive_directions_polarity[`AXIS_TWO] : ~positive_directions_polarity[`AXIS_TWO],
        in_positive_directions[`AXIS_ONE] ? positive_directions_polarity[`AXIS_ONE] : ~positive_directions_polarity[`AXIS_ONE]
    };
endmodule
