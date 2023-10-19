
module Simple_Pulse_Issuer_V1_1 (
    input i_sys_clock,
    input i_config,
    input [8:0] i_config_pulse_width_bits,
    input i_config_pulse_enabling_voltage_polarity,

    input i_reset,
    input i_enable,
    input i_reverse_direction,

    output o_pulse,
    output o_reverse_direction
);
    // 配置
    reg [8:0] pulse_width;
    reg pulse_enabling_voltage_polarity;

    reg should_reverse_direction;

    // 输出
    reg is_under_emitting;
    reg is_reversing_direction;

    assign o_pulse = is_under_emitting ? pulse_enabling_voltage_polarity : ~pulse_enabling_voltage_polarity;

    always @(posedge i_sys_clock) begin
        if (i_config) begin
            pulse_width <= i_config_pulse_width_bits;
            pulse_enabling_voltage_polarity <= i_config_pulse_enabling_voltage_polarity;
        end
    end

    reg [8:0] pulse_width_counter;
    wire [8:0] pulse_width_counter_minus_one;

    Adder subtractor (
        .DataA(pulse_width_counter),
        .DataB(9'h1ff),
        .Result(pulse_width_counter_minus_one)
    );

    always @(posedge i_sys_clock) begin
        if (i_enable) begin
            pulse_width_counter <= pulse_width;
        end
        if (is_under_emitting || is_reversing_direction) begin
            if (pulse_width_counter == 0) begin
                pulse_width_counter <= pulse_width;
            end else begin
                pulse_width_counter <= pulse_width_counter_minus_one;
            end
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_emitting <= 0;
            is_reversing_direction <= 0;
            should_reverse_direction <= 0;
        end
        if (i_enable) begin
            is_under_emitting <= 1;
            should_reverse_direction <= i_reverse_direction;
        end
        if (pulse_width_counter == 0) begin
            if (is_under_emitting) begin
                is_reversing_direction <= should_reverse_direction;
                is_under_emitting <= 0;
            end else begin
                is_reversing_direction <= 0;
            end
        end
    end

    reg reverse_direction;
    assign o_reverse_direction = reverse_direction;

    always @(posedge i_sys_clock) begin
        if (reverse_direction) begin
            reverse_direction <= 0;
        end
        if (is_reversing_direction && pulse_width_counter == 0) begin
            reverse_direction <= 1;
        end
    end

endmodule
