`define CROSS_AXIS_COMMAND_SIZE_IN_BYTES 10
`define SINGLE_AXIS_COMMAND_SIZE_IN_BYTES 20
`define AXIS_NUMBER 3

module Composed_Serialized_Motion_Orchestrator (
    input i_sys_clock,

    input i_config_data_ready,
    input [15:0] i_config_pulse_width,
    input i_config_positive_direction_voltage_polarity,
    input i_config_pulse_enabling_voltage_polarity,

    input i_cross_axis_bufferring_command_ready,
    input i_single_axis_bufferring_command_ready,
    input [7:0] i_bufferring_command_bits,

    input i_start,
    input i_reset,

    output [15:0] o_command_no_under_execution,
    output [15:0] o_elapsed_time,

    output [31:0] o_axis1_position,
    output [31:0] o_axis2_position,
    output [31:0] o_axis3_position,

    output o_axis1_direction,
    output o_axis1_pulse,
    output o_axis2_direction,
    output o_axis2_pulse,
    output o_axis3_direction,
    output o_axis3_pulse
);
    localparam GREATEST_CALCULATION_PERIOD = 4;
    localparam FIRST_DELAY_TO_PREPARE_COMMANDS = 32'h100;

    wire cross_axis_command_ready;
    wire [8 * (`CROSS_AXIS_COMMAND_SIZE_IN_BYTES) - 1:0] cross_axis_command_bits;

    reg is_under_motion;
    reg [15:0] time_counter;
    reg [31:0] period_counter;

    assign o_elapsed_time = time_counter;

    wire has_no_next_command;
    wire should_prepare_next_motion_commands = is_under_motion && time_counter == 0 && period_counter == 0;

    Composed_Cross_Axis_Command_Buffer cross_axis_command_buffer (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_data_ready(i_cross_axis_bufferring_command_ready),
        .i_data_bits(i_bufferring_command_bits),
        .i_read_enable(should_prepare_next_motion_commands),
        .o_command_ready(cross_axis_command_ready),
        .o_command_bits(cross_axis_command_bits),
        .o_empty(has_no_next_command)
    );

    reg should_read_single_axis_commands;
    reg [2:0] prepared_axis_count;
    wire [2:0] next_prepared_axis_count = prepared_axis_count + 1;

    wire single_axis_command_ready;

    always @(posedge i_sys_clock) begin
        if (should_prepare_next_motion_commands) begin
            should_read_single_axis_commands <= 1'b1;
            prepared_axis_count <= 0;
        end else if (single_axis_command_ready && next_prepared_axis_count != `AXIS_NUMBER) begin
            should_read_single_axis_commands <= 1'b1;
            prepared_axis_count <= next_prepared_axis_count;
        end else begin
            should_read_single_axis_commands <= 1'b0;
        end
    end


    wire [8 * (`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES) - 1:0] single_axis_command_bits;

    Composed_Single_Axis_Command_Buffer single_axis_command_buffer (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_data_ready(i_single_axis_bufferring_command_ready),
        .i_data_bits(i_bufferring_command_bits),
        .i_read_enable(should_read_single_axis_commands),
        .o_command_ready(single_axis_command_ready),
        .o_command_bits(single_axis_command_bits)
    );

    wire cross_axis_command_decoded;
    wire [15:0] decoded_command_no;
    wire [15:0] decoded_motion_time;
    wire [31:0] decoded_period;

    Cross_Axis_Motion_Command_Decoder cross_axis_command_decoder (
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(cross_axis_command_ready),
        .i_instruction_bits(cross_axis_command_bits),

        .o_ready(cross_axis_command_decoded),
        .o_command_no(decoded_command_no),
        .o_motion_time(decoded_motion_time),
        .o_period(decoded_period),
        .o_start_offset()
    );

    wire decoded_is_at_rest;
    wire [35:0] decoded_resting_position;

    wire decoded_is_polynomial_3rd_degree;
    wire [35:0] decoded_a3_polynomial_3rd_degree;
    wire [35:0] decoded_a2_polynomial_3rd_degree;
    wire [35:0] decoded_a1_polynomial_3rd_degree;
    wire [35:0] decoded_a0_polynomial_3rd_degree;

    Single_Axis_Motion_Command_Decoder single_axis_command_decoder (
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(single_axis_command_ready),
        .i_instruction_bits(single_axis_command_bits),

        .o_is_at_rest(decoded_is_at_rest),
        .o_resting_position(decoded_resting_position),

        .o_is_polynomial_3rd_degree(decoded_is_polynomial_3rd_degree),
        .o_a3_polynomial_3rd_degree(decoded_a3_polynomial_3rd_degree),
        .o_a2_polynomial_3rd_degree(decoded_a2_polynomial_3rd_degree),
        .o_a1_polynomial_3rd_degree(decoded_a1_polynomial_3rd_degree),
        .o_a0_polynomial_3rd_degree(decoded_a0_polynomial_3rd_degree)
    );

    reg [15:0] next_command_no;
    reg [15:0] next_motion_time;
    reg [31:0] next_period;

    reg [1:0] buffered_axis_no;
    reg [`AXIS_NUMBER - 1:0] next_is_at_rest;
    reg [`AXIS_NUMBER * 36 - 1:0] next_resting_positions;
    reg [`AXIS_NUMBER - 1:0] next_is_polynomial_3rd_degrees;
    reg [`AXIS_NUMBER * 36 - 1:0] next_a3_polynomial_3rd_degree;
    reg [`AXIS_NUMBER * 36 - 1:0] next_a2_polynomial_3rd_degree;
    reg [`AXIS_NUMBER * 36 - 1:0] next_a1_polynomial_3rd_degree;
    reg [`AXIS_NUMBER * 36 - 1:0] next_a0_polynomial_3rd_degree;


    // 解析下一组命令，这里需要注意: 计算的周期必须比读取命令并且解析命令快
    always @(posedge i_sys_clock) begin
        if (cross_axis_command_decoded) begin
            next_command_no <= decoded_command_no;
            next_motion_time <= decoded_motion_time;
            next_period <= decoded_period;
        end
        if (decoded_is_at_rest || decoded_is_polynomial_3rd_degree) begin
            buffered_axis_no <= buffered_axis_no + 1;
            if (buffered_axis_no == 0) begin
                next_is_at_rest[0] <= decoded_is_at_rest;
                next_resting_positions[35:0] <= decoded_resting_position;

                next_is_polynomial_3rd_degrees[0] <= decoded_is_polynomial_3rd_degree;
                next_a3_polynomial_3rd_degree[35:0] <= decoded_a3_polynomial_3rd_degree;
                next_a2_polynomial_3rd_degree[35:0] <= decoded_a2_polynomial_3rd_degree;
                next_a1_polynomial_3rd_degree[35:0] <= decoded_a1_polynomial_3rd_degree;
                next_a0_polynomial_3rd_degree[35:0] <= decoded_a0_polynomial_3rd_degree;
            end else if (buffered_axis_no == 1) begin
                next_is_at_rest[1] <= decoded_is_at_rest;
                next_resting_positions[71:36] <= decoded_resting_position;

                next_is_polynomial_3rd_degrees[1] <= decoded_is_polynomial_3rd_degree;
                next_a3_polynomial_3rd_degree[71:36] <= decoded_a3_polynomial_3rd_degree;
                next_a2_polynomial_3rd_degree[71:36] <= decoded_a2_polynomial_3rd_degree;
                next_a1_polynomial_3rd_degree[71:36] <= decoded_a1_polynomial_3rd_degree;
                next_a0_polynomial_3rd_degree[71:36] <= decoded_a0_polynomial_3rd_degree;
            end else if (buffered_axis_no == 2) begin
                next_is_at_rest[2] <= decoded_is_at_rest;
                next_resting_positions[107:72] <= decoded_resting_position;

                next_is_polynomial_3rd_degrees[2] <= decoded_is_polynomial_3rd_degree;
                next_a3_polynomial_3rd_degree[107:72] <= decoded_a3_polynomial_3rd_degree;
                next_a2_polynomial_3rd_degree[107:72] <= decoded_a2_polynomial_3rd_degree;
                next_a1_polynomial_3rd_degree[107:72] <= decoded_a1_polynomial_3rd_degree;
                next_a0_polynomial_3rd_degree[107:72] <= decoded_a0_polynomial_3rd_degree;
            end
        end else if (buffered_axis_no == `AXIS_NUMBER) begin
            buffered_axis_no <= 0;
        end
    end

    reg has_read_from_buffer;

    wire [31:0] period_counter_plus_one = period_counter + 1;
    wire [15:0] time_counter_plus_one = time_counter + 1;

    reg [15:0] current_command_no;
    reg [15:0] current_motion_time;
    reg [31:0] current_period;

    reg [`AXIS_NUMBER - 1:0] current_is_at_rest;
    reg [`AXIS_NUMBER * 36 - 1:0] current_resting_positions;
    reg [`AXIS_NUMBER - 1:0] current_is_polynomial_3rd_degrees;
    reg [`AXIS_NUMBER * 36 - 1:0] current_a3_polynomial_3rd_degree;
    reg [`AXIS_NUMBER * 36 - 1:0] current_a2_polynomial_3rd_degree;
    reg [`AXIS_NUMBER * 36 - 1:0] current_a1_polynomial_3rd_degree;
    reg [`AXIS_NUMBER * 36 - 1:0] current_a0_polynomial_3rd_degree;

    // 比has_no_next_command延迟一个执行周期
    reg should_stop_next_execution;
    // 对于切换到下一条命令不需要流水线实现，只要在周期内完成计算即可
    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_motion <= 1'b0;
        end else if (i_start) begin
            // 进入准备阶段
            is_under_motion <= 1;
            time_counter <= 0;
            period_counter <= 0;
            current_command_no <= 0;
            current_period <= FIRST_DELAY_TO_PREPARE_COMMANDS;
            current_motion_time <= 1;
            should_stop_next_execution <= has_no_next_command;
        end else if (is_under_motion) begin
            if (period_counter_plus_one == current_period) begin
                period_counter <= 0;
                if (time_counter_plus_one == current_motion_time) begin
                    should_stop_next_execution <= has_no_next_command;
                    is_under_motion <= ~should_stop_next_execution;
                    time_counter <= 0;
                    current_command_no <= next_command_no;
                    current_motion_time <= next_motion_time;
                    current_period <= next_period;
                    current_is_at_rest <= next_is_at_rest;
                    current_resting_positions <= next_resting_positions;
                    current_is_polynomial_3rd_degrees <= next_is_polynomial_3rd_degrees;
                    current_a3_polynomial_3rd_degree <= next_a3_polynomial_3rd_degree;
                    current_a2_polynomial_3rd_degree <= next_a2_polynomial_3rd_degree;
                    current_a1_polynomial_3rd_degree <= next_a1_polynomial_3rd_degree;
                    current_a0_polynomial_3rd_degree <= next_a0_polynomial_3rd_degree;
                end else begin
                    time_counter <= time_counter_plus_one;
                end
            end else begin
                period_counter <= period_counter_plus_one;
            end
        end
    end

    reg [1:0] axis_no_under_calculation;

    reg is_polynomial_3rd_degree;
    wire [35:0] a3_polynomial_3rd_degree =
                axis_no_under_calculation == 2'd1 ? current_a3_polynomial_3rd_degree[35:0] :
                    axis_no_under_calculation == 2'd2 ? current_a3_polynomial_3rd_degree[71:36] :
                        axis_no_under_calculation == 2'd3 ? current_a3_polynomial_3rd_degree[107:72] : 0;
    wire [35:0] a2_polynomial_3rd_degree =
                axis_no_under_calculation == 2'd1 ? current_a2_polynomial_3rd_degree[35:0] :
                    axis_no_under_calculation == 2'd2 ? current_a2_polynomial_3rd_degree[71:36] :
                        axis_no_under_calculation == 2'd3 ? current_a2_polynomial_3rd_degree[107:72] : 0;
    wire [35:0] a1_polynomial_3rd_degree =
                axis_no_under_calculation == 2'd1 ? current_a1_polynomial_3rd_degree[35:0] :
                    axis_no_under_calculation == 2'd2 ? current_a1_polynomial_3rd_degree[71:36] :
                        axis_no_under_calculation == 2'd3 ? current_a1_polynomial_3rd_degree[107:72] : 0;
    wire [35:0] a0_polynomial_3rd_degree =
                axis_no_under_calculation == 2'd1 ? current_a0_polynomial_3rd_degree[35:0] :
                    axis_no_under_calculation == 2'd2 ? current_a0_polynomial_3rd_degree[71:36] :
                        axis_no_under_calculation == 2'd3 ? current_a0_polynomial_3rd_degree[107:72] : 0;

    wire position_calculated;

    always @(posedge i_sys_clock) begin
        if (is_under_motion) begin
            if (period_counter == 0) begin
                axis_no_under_calculation <= 2'd1;
                is_polynomial_3rd_degree <= 1'b1;
            end else begin
                if (axis_no_under_calculation != 0) begin
                    if (position_calculated) begin
                        if (axis_no_under_calculation == `AXIS_NUMBER) begin
                            axis_no_under_calculation <= 2'd0;
                        end else begin
                            axis_no_under_calculation <= axis_no_under_calculation + 1;
                            is_polynomial_3rd_degree <= 1'b1;
                        end
                    end else begin
                        is_polynomial_3rd_degree <= 1'b0;
                    end
                end
            end
        end else begin
            axis_no_under_calculation <= 2'd0;
        end
    end

    wire [35:0] position_bits;

    Composed_Serialized_Motion_Calculator motion_calculator (
        .i_sys_clock(i_sys_clock),
        .i_unsigned_t(time_counter),

        .i_is_3rd_degree_polynomial(is_polynomial_3rd_degree),
        .i_3rd_degree_polynomial_a3(a3_polynomial_3rd_degree),
        .i_3rd_degree_polynomial_a2(a2_polynomial_3rd_degree),
        .i_3rd_degree_polynomial_a1(a1_polynomial_3rd_degree),
        .i_3rd_degree_polynomial_a0(a0_polynomial_3rd_degree),

        .o_position_ready(position_calculated),
        .o_position_bits(position_bits)
    );

    wire enable_output = is_under_motion & period_counter_plus_one == current_period & current_command_no != 0;

    Differential_Periodical_Pulse_Issuer axis1_pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),

        .i_output_enable(enable_output),

        .i_reset(),
        .i_switch_to_next(period_counter == 0),
        .i_next_position_ready(position_calculated && axis_no_under_calculation == 2'd1),
        .i_next_position_bits(position_bits),

        .o_pulse(o_axis1_pulse),
        .o_direction(o_axis1_direction)
    );

    Differential_Periodical_Pulse_Issuer axis2_pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),


        .i_reset(),
        .i_switch_to_next(period_counter == 0),
        .i_next_position_ready(position_calculated && axis_no_under_calculation == 2'd2),
        .i_next_position_bits(position_bits),

        .i_output_enable(enable_output),

        .o_pulse(o_axis2_pulse),
        .o_direction(o_axis2_direction)
    );

    Differential_Periodical_Pulse_Issuer axis3_pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),


        .i_reset(),
        .i_switch_to_next(period_counter == 0),
        .i_next_position_ready(position_calculated && axis_no_under_calculation == 2'd3),
        .i_next_position_bits(position_bits),

        .i_output_enable(enable_output),

        .o_pulse(o_axis3_pulse),
        .o_direction(o_axis3_direction)
    );

endmodule

module Composed_Cross_Axis_Command_Buffer (
    input i_sys_clock,
    input i_reset,
    input i_data_ready,
    input [7:0] i_data_bits,
    input i_read_enable,
    output o_command_ready,
    output [8 * (`CROSS_AXIS_COMMAND_SIZE_IN_BYTES) - 1: 0] o_command_bits,
    output o_empty
);
    reg is_reading;
    reg read_data_ready;
    reg [$clog2(`CROSS_AXIS_COMMAND_SIZE_IN_BYTES):0] count;
    wire [$clog2(`CROSS_AXIS_COMMAND_SIZE_IN_BYTES):0] next_count = count + 1;

    always @(posedge i_sys_clock) begin
        if (i_read_enable) begin
            is_reading <= ~o_empty;
            count <= 0;
        end else if (is_reading) begin
            count <= next_count;
            if (next_count ==  `CROSS_AXIS_COMMAND_SIZE_IN_BYTES) begin
                is_reading <= 0;
            end
        end
        read_data_ready <= is_reading;
    end

    wire [7:0] read_data;

    Cross_Axis_Motion_Command_FIFO cross_axis_command_buffer (
        .Data(i_data_bits),
        .WrClock(i_sys_clock),
        .WrEn(i_data_ready),
        .RdClock(i_sys_clock),
        .RdEn(is_reading),
        .Reset(i_reset),
        .RPReset(i_reset),
        .Q(read_data),
        .Empty(o_empty),
        .Full(),
        .AlmostEmpty(),
        .AlmostFull());

    Bits_Connector_Byte_To_N_Bytes #(.N(`CROSS_AXIS_COMMAND_SIZE_IN_BYTES)) bits_connector (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_data_ready(read_data_ready),
        .i_data_bits(read_data),
        .o_data_ready(o_command_ready),
        .o_data_bits(o_command_bits)
    );
endmodule


module Composed_Single_Axis_Command_Buffer (
    input i_sys_clock,
    input i_reset,
    input i_data_ready,
    input [7:0] i_data_bits,
    input i_read_enable,
    output o_command_ready,
    output [8 * (`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES) - 1: 0] o_command_bits
);
    wire no_more_data;
    reg is_reading;
    reg read_data_ready;
    reg [$clog2(`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES):0] count;
    wire [$clog2(`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES):0] next_count = count + 1;

    always @(posedge i_sys_clock) begin
        if (i_read_enable) begin
            is_reading <= ~no_more_data;
            count <= 0;
        end else if (is_reading) begin
            count <= next_count;
            if (next_count ==  `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES) begin
                is_reading <= 0;
            end
        end
        read_data_ready <= is_reading;
    end

    wire [7:0] read_data;

    Axis_Motion_Command_FIFO axis_motion_command_buffer (
        .Data(i_data_bits),
        .WrClock(i_sys_clock),
        .WrEn(i_data_ready),
        .RdClock(i_sys_clock),
        .RdEn(is_reading),
        .Reset(i_reset),
        .RPReset(i_reset),
        .Q(read_data),
        .Empty(no_more_data),
        .Full(),
        .AlmostEmpty(),
        .AlmostFull());

    Bits_Connector_Byte_To_N_Bytes #(.N(`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES)) bits_connector (
        .i_sys_clock(i_sys_clock),
        .i_reset(i_reset),
        .i_data_ready(read_data_ready),
        .i_data_bits(read_data),
        .o_data_ready(o_command_ready),
        .o_data_bits(o_command_bits)
    );
endmodule

module Composed_Serialized_Motion_Calculator (
    input i_sys_clock,
    input [15:0] i_unsigned_t,

    input [35:0] i_is_3rd_degree_polynomial,
    input [35:0] i_3rd_degree_polynomial_a3,
    input [35:0] i_3rd_degree_polynomial_a2,
    input [35:0] i_3rd_degree_polynomial_a1,
    input [35:0] i_3rd_degree_polynomial_a0,

    output o_position_ready,
    output [35:0] o_position_bits
);

    wire [35:0] addend1;
    wire [35:0] addend2;
    wire [71:0] sum;

    Signed_True_Form_Adder_Substractor_64Bit adder_instance (
        .i_is_adding(1'b1),
        .i_a({addend1[35], 28'd0, addend1[34:0]}),
        .i_b({addend2[35], 28'd0, addend2[34:0]}),
        .o_result(sum)
    );

    wire [35:0] multiplier;
    wire [35:0] multiplicand;
    wire [71:0] product;

    Signed_True_Form_Multiplier_36x36 multiplier_instance (
        .i_mulplier(multiplier),
        .i_multiplicand(multiplicand),
        .o_product(product)
    );

    Serialized_Motion_Calculator calculator_instance (
        .i_sys_clock(i_sys_clock),
        .i_unsigned_t(i_unsigned_t),
        .i_is_3rd_degree_polynomial(i_is_3rd_degree_polynomial),
        .i_3rd_degree_polynomial_a3(i_3rd_degree_polynomial_a3),
        .i_3rd_degree_polynomial_a2(i_3rd_degree_polynomial_a2),
        .i_3rd_degree_polynomial_a1(i_3rd_degree_polynomial_a1),
        .i_3rd_degree_polynomial_a0(i_3rd_degree_polynomial_a0),

        .o_multipler(multiplier),
        .o_multiplicand(multiplicand),
        .i_product(product),

        .o_addend1(addend1),
        .o_addend2(addend2),
        .i_sum({sum[71], sum[34:0]}),

        .o_position_ready(o_position_ready),
        .o_position_bits(o_position_bits)
    );
endmodule