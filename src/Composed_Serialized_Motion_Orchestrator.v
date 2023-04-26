`include "./include/config.vh"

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

    initial begin
        is_under_motion <= 1'b0;
    end

    assign o_elapsed_time = time_counter;
    wire time_counter_euqaling_0 = time_counter == 0;
    wire has_no_next_command;
    wire period_counter_equaling_0 = (period_counter[31:16] == 0) && (period_counter[15:0] == 0);
    wire should_prepare_next_motion_commands = is_under_motion && time_counter_euqaling_0 && period_counter_equaling_0;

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


    reg [15:0] next_command_no;
    reg [15:0] next_motion_time;
    reg [31:0] next_period;

    reg [1:0] buffered_axis_no;
    reg [`AXIS_NUMBER * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:0] next_single_axis_commands;

    // 解析下一组命令，这里需要注意: 计算的周期必须比读取命令并且解析命令快
    always @(posedge i_sys_clock) begin
        if (cross_axis_command_decoded) begin
            next_command_no <= decoded_command_no;
            next_motion_time <= decoded_motion_time;
            next_period <= decoded_period;
        end
        if (single_axis_command_ready) begin
            buffered_axis_no <= buffered_axis_no + 1;
            if (buffered_axis_no == 0) begin
                next_single_axis_commands[`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:0] <= single_axis_command_bits;
            end else if (buffered_axis_no == 1) begin
                next_single_axis_commands[2 * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8] <= single_axis_command_bits;
            end else if (buffered_axis_no == 2) begin
                next_single_axis_commands[3 * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:2 * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8] <= single_axis_command_bits;
            end
        end else if (buffered_axis_no == `AXIS_NUMBER) begin
            buffered_axis_no <= 0;
        end
    end

    wire [31:0] period_counter_plus_one = period_counter + 1;
    wire [15:0] time_counter_plus_one = time_counter + 1;

    reg [15:0] current_command_no;
    reg [15:0] current_motion_time;
    reg [31:0] current_period;

    initial begin
        current_command_no <= 16'd0;
    end

    reg [`AXIS_NUMBER * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:0] current_single_axis_commands;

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
                    current_single_axis_commands <= next_single_axis_commands;
                end else begin
                    time_counter <= time_counter_plus_one;
                end
            end else begin
                period_counter <= period_counter_plus_one;
            end
        end
    end

    wire is_truely_under_motion = is_under_motion && current_command_no != 0;
    reg should_decode_motion_command;
    reg should_start_transform;
    reg [1:0] axis_no_under_calculation;

    wire motion_position_calculated;
    wire transformed_position_calculated;
    reg diff_calculated;
    reg [1:0] axis_no_under_diff_calculation;

    initial begin
        should_decode_motion_command <= 1'b0;
        axis_no_under_calculation <= 2'd0;
    end

    localparam CACULATE_MOTION = 0;
    localparam CACULATE_VECTOR = 1;

    reg calculation_stage;

    always @(posedge i_sys_clock) begin
        diff_calculated <= transformed_position_calculated;
        if (diff_calculated) begin
            axis_no_under_diff_calculation <= axis_no_under_diff_calculation + 1;
        end
        if (is_truely_under_motion) begin
            if (period_counter_equaling_0) begin
                calculation_stage <= CACULATE_MOTION;
                axis_no_under_calculation <= 2'd1;
                should_decode_motion_command <= 1'b1;
                should_start_transform <= 1'b0;
            end else if (calculation_stage == CACULATE_MOTION) begin
                if (axis_no_under_calculation != 0) begin
                    if (motion_position_calculated) begin
                        if (axis_no_under_calculation == `AXIS_NUMBER) begin
                            should_decode_motion_command <= 1'b0;
                            // next stage
                            axis_no_under_calculation <= 2'd1;
                            axis_no_under_diff_calculation <= 2'd1;
                            calculation_stage <= CACULATE_VECTOR;
                            should_start_transform <= 1'b1;
                        end else begin
                            axis_no_under_calculation <= axis_no_under_calculation + 1;
                            should_decode_motion_command <= 1'b1;
                        end
                    end else begin
                        should_decode_motion_command <= 1'b0;
                    end
                end
            end else begin
                if (axis_no_under_calculation != 0) begin
                    if (transformed_position_calculated) begin
                        if (axis_no_under_calculation == `AXIS_NUMBER) begin
                            axis_no_under_calculation <= 2'd0;
                            should_start_transform <= 1'b0;
                        end else begin
                            axis_no_under_calculation <= axis_no_under_calculation + 1;
                            should_start_transform <= 1'b1;
                        end
                    end else begin
                        should_start_transform <= 1'b0;
                    end
                end
            end
        end
    end

    wire is_caclulating_axis_1 = axis_no_under_calculation == 2'd1;
    wire is_caclulating_axis_2 = axis_no_under_calculation == 2'd2;
    wire is_caclulating_axis_3 = axis_no_under_calculation == 2'd3;

    wire [`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:0] motion_command_bits =
                                                            is_caclulating_axis_2 ?
                                                                current_single_axis_commands[2 * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8] :
                                                                is_caclulating_axis_3 ?
                                                                    current_single_axis_commands[3 * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:2 * `SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8] : current_single_axis_commands[`SINGLE_AXIS_COMMAND_SIZE_IN_BYTES * 8 - 1:0];

    wire decoded_is_at_rest;
    wire [36:0] decoded_resting_position;

    wire decoded_is_polynomial_3rd_degree;
    wire [36:0] decoded_a3_polynomial_3rd_degree;
    wire [36:0] decoded_a2_polynomial_3rd_degree;
    wire [36:0] decoded_a1_polynomial_3rd_degree;
    wire [36:0] decoded_a0_polynomial_3rd_degree;


    wire decoded_is_simple_harmonic;
    wire [36:0] decoded_amplitude_simple_harmonic;
    wire [19:0] decoded_omega_simple_harmonic;
    wire [19:0] decoded_phi0_simple_harmonic;
    wire [36:0] decoded_p0_simple_harmonic;

    Single_Axis_Motion_Command_Decoder single_axis_command_decoder (
        .i_sys_clock(i_sys_clock),
        .i_instruction_ready(should_decode_motion_command),
        .i_instruction_bits(motion_command_bits),

        .o_is_at_rest(decoded_is_at_rest),
        .o_resting_position(decoded_resting_position),

        .o_is_polynomial_3rd_degree(decoded_is_polynomial_3rd_degree),
        .o_a3_polynomial_3rd_degree(decoded_a3_polynomial_3rd_degree),
        .o_a2_polynomial_3rd_degree(decoded_a2_polynomial_3rd_degree),
        .o_a1_polynomial_3rd_degree(decoded_a1_polynomial_3rd_degree),
        .o_a0_polynomial_3rd_degree(decoded_a0_polynomial_3rd_degree),

        .o_is_simple_harmonic(decoded_is_simple_harmonic),
        .o_amplitude_simple_harmonic(decoded_amplitude_simple_harmonic),
        .o_omega_simple_harmonic(decoded_omega_simple_harmonic),
        .o_phi0_simple_harmonic(decoded_phi0_simple_harmonic),
        .o_p0_simple_harmonic(decoded_p0_simple_harmonic)
    );

    reg [19:0] axis1_phi_t;
    reg [19:0] axis2_phi_t;
    reg [19:0] axis3_phi_t;

    wire [19:0] phi_next_bits;

    reg [36:0] axis1_next_motion_position;
    reg [36:0] axis2_next_motion_position;
    reg [36:0] axis3_next_motion_position;

    wire [36:0] calculated_motion_position_bits;

    always @(posedge i_sys_clock) begin
        if (motion_position_calculated) begin
            if (is_caclulating_axis_1) begin
                axis1_phi_t <= phi_next_bits;
                axis1_next_motion_position <= calculated_motion_position_bits;
            end else if (is_caclulating_axis_2) begin
                axis2_phi_t <= phi_next_bits;
                axis2_next_motion_position <= calculated_motion_position_bits;
            end else if (is_caclulating_axis_3) begin
                axis3_phi_t <= phi_next_bits;
                axis3_next_motion_position <= calculated_motion_position_bits;
            end
        end
    end

    wire [36:0] axis1_position;
    wire [36:0] axis2_position;
    wire [36:0] axis3_position;

    wire [36:0] pt = time_counter_euqaling_0 ? decoded_a0_polynomial_3rd_degree :
        is_caclulating_axis_2 ? axis2_position :
            is_caclulating_axis_3 ? axis3_position: axis1_position;

    wire [19:0] phi_t = time_counter_euqaling_0 ? decoded_phi0_simple_harmonic :
            is_caclulating_axis_2 ? axis2_phi_t :
                is_caclulating_axis_3 ? axis3_phi_t: axis1_phi_t;


    wire [64:0] vector_addend1;
    wire [64:0] vector_addend2;

    wire [64:0] motion_addend1;
    wire [64:0] motion_addend2;

    wire [64:0] addend1 = calculation_stage == CACULATE_MOTION ? motion_addend1 : vector_addend1;
    wire [64:0] addend2 = calculation_stage == CACULATE_MOTION ? motion_addend2 : vector_addend2;
    wire [64:0] sum;

    Signed_True_Form_Adder_Substractor_64Bit adder_instance (
        .i_is_adding(1'b1),
        .i_a(addend1),
        .i_b(addend2),
        .o_result(sum)
    );

    wire [36:0] motion_multiplier;
    wire [36:0] motion_multiplicand;

    wire [36:0] vector_multiplier;
    wire [36:0] vector_multiplicand;

    wire [36:0] multiplier = calculation_stage == CACULATE_MOTION ? motion_multiplier : vector_multiplier;
    wire [36:0] multiplicand = calculation_stage == CACULATE_MOTION ? motion_multiplicand : vector_multiplicand;
    wire [72:0] product;

    Signed_True_Form_Multiplier_36x36 multiplier_instance (
        .i_mulplier(multiplier),
        .i_multiplicand(multiplicand),
        .o_product(product)
    );

    Serialized_Motion_Calculator calculator_instance (
        .i_sys_clock(i_sys_clock),
        .i_unsigned_t(time_counter),

        .i_is_3rd_degree_polynomial(decoded_is_polynomial_3rd_degree),
        .i_3a3(decoded_a3_polynomial_3rd_degree),
        .i_3a3_plus_2a2(decoded_a2_polynomial_3rd_degree),
        .i_a1_plus_a2_plus_a3(decoded_a1_polynomial_3rd_degree),
        .i_pt(pt),

        .i_is_harmonic(decoded_is_simple_harmonic),
        .i_amplitude_bits(decoded_amplitude_simple_harmonic),
        .i_omega_bits(decoded_omega_simple_harmonic),
        .i_phi_t_bits(phi_t),
        .i_p0_bits(decoded_p0_simple_harmonic),
        .o_phi_next_bits(phi_next_bits),

        .o_multipler(motion_multiplier),
        .o_multiplicand(motion_multiplicand),
        .i_product(product),

        .o_addend1(motion_addend1),
        .o_addend2(motion_addend2),
        .i_sum(sum),

        .o_position_ready(motion_position_calculated),
        .o_position_bits(calculated_motion_position_bits)
    );

    wire [36:0] calculated_transformed_position;
    reg [36:0] axis1_next_transformed_position;
    reg [36:0] axis2_next_transformed_position;
    reg [36:0] axis3_next_transformed_position;

    always @(posedge i_sys_clock) begin
        if (transformed_position_calculated) begin
            if (axis_no_under_calculation == 2'd1) begin
                axis1_next_transformed_position <= calculated_transformed_position;
            end else if (axis_no_under_calculation == 2'd2) begin
                axis2_next_transformed_position <= calculated_transformed_position;
            end else if (axis_no_under_calculation == 2'd3) begin
                axis3_next_transformed_position <= calculated_transformed_position;
            end
        end
    end

    Vector3_Inner_Product vector3_inner_product_instance (
        .i_sys_clock(i_sys_clock),
        .i_start_calculation(should_start_transform),
        .i_reset(i_reset),
        .i_a_is_1(is_caclulating_axis_1),
        .i_a_bits(),
        .i_b_is_1(is_caclulating_axis_2),
        .i_b_bits(),
        .i_c_is_1(is_caclulating_axis_3),
        .i_c_bits(),
        .i_x_bits(axis1_next_motion_position),
        .i_y_bits(axis2_next_motion_position),
        .i_z_bits(axis3_next_motion_position),
        .o_result_ready(transformed_position_calculated),
        .o_result_bits(calculated_transformed_position),

        .o_multiplier(vector_multiplier),
        .o_multiplicand(vector_multiplicand),
        .i_product(product),

        .o_addend1({ vector_addend1[64], vector_addend1[35:0] }),
        .o_addend2({ vector_addend2[64], vector_addend2[35:0] }),
        .i_sum({ sum[64], sum[35:0] })
    );

    wire enable_output = is_truely_under_motion && (period_counter_plus_one[31:16] == current_period[31:16] && period_counter_plus_one[15:0] == current_period[15:0]);
    wire should_switch_to_next = is_truely_under_motion && period_counter_equaling_0;

    wire [64:0] diff;

    Differential_Periodical_Pulse_Issuer axis1_pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),

        .i_output_enable(enable_output),

        .i_reset(i_reset),
        .i_switch_to_next(should_switch_to_next),
        .i_next_position_bits(axis1_next_transformed_position),
        .i_diff_ready(diff_calculated && axis_no_under_diff_calculation == 2'd1),
        .i_difference_bits({diff[64], diff[7:0]}),

        .o_pulse(o_axis1_pulse),
        .o_direction(o_axis1_direction),

        .o_position_bits(axis1_position)
    );

    Differential_Periodical_Pulse_Issuer axis2_pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),


        .i_reset(i_reset),
        .i_switch_to_next(should_switch_to_next),
        .i_next_position_bits(axis2_next_transformed_position),
        .i_diff_ready(diff_calculated && axis_no_under_diff_calculation == 2'd2),
        .i_difference_bits({diff[64], diff[7:0]}),

        .i_output_enable(enable_output),

        .o_pulse(o_axis2_pulse),
        .o_direction(o_axis2_direction),

        .o_position_bits(axis2_position)
    );

    Differential_Periodical_Pulse_Issuer axis3_pulse_issuer (
        .i_sys_clock(i_sys_clock),
        .i_config_data_ready(i_config_data_ready),
        .i_config_pulse_width(i_config_pulse_width),
        .i_config_positive_direction_voltage_polarity(i_config_positive_direction_voltage_polarity),
        .i_config_pulse_enabling_voltage_polarity(i_config_pulse_enabling_voltage_polarity),


        .i_reset(i_reset),
        .i_switch_to_next(should_switch_to_next),
        .i_next_position_bits(axis3_next_transformed_position),
        .i_diff_ready(diff_calculated && axis_no_under_diff_calculation == 2'd3),
        .i_difference_bits({diff[64], diff[7:0]}),

        .i_output_enable(enable_output),

        .o_pulse(o_axis3_pulse),
        .o_direction(o_axis3_direction),

        .o_position_bits(axis3_position)
    );

    wire [32:0] axis_next_position = {calculated_transformed_position[36], calculated_transformed_position[35:4] + 1};
    wire [36:0] axis_position_36bits = axis_no_under_diff_calculation == 2'd2 ? axis2_position :
            axis_no_under_diff_calculation == 2'd3 ? axis3_position: axis1_position;
    wire [32:0] axis_position = {axis_position_36bits[36], axis_position_36bits[35:4] + 1};

    Signed_True_Form_Adder_Substractor_64Bit substractor_instance (
        .i_is_adding(1'b0),
        .i_a({axis_next_position[32], 32'd0, axis_next_position[31:0]}),
        .i_b({axis_position[32], 32'd0, axis_position[31:0]}),
        .o_result(diff)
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
