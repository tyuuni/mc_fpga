
module Simple_Pulse_Issuer_V1_1 (
    input i_sys_clock,
    input i_config,
    input [7:0] i_config_pulse_width_bits,
    input i_config_pulse_enabling_voltage_polarity,

    input i_reset,
    input i_enable,

    output o_pulse
);
    // 配置
    reg [7:0] pulse_width;
    reg pulse_enabling_voltage_polarity;

    // 输出
    reg is_under_emitting;
    reg is_emitting_enabling_part;
    reg [7:0] pulse_width_counter;

    wire [7:0] pulse_width_counter_plus_one = pulse_width_counter + 1;

    assign o_pulse = is_under_emitting ? pulse_enabling_voltage_polarity : ~pulse_enabling_voltage_polarity;

    always @(posedge i_sys_clock) begin
        if (i_config) begin
            pulse_width <= i_config_pulse_width_bits;
            pulse_enabling_voltage_polarity <= i_config_pulse_enabling_voltage_polarity;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_reset) begin
            is_under_emitting <= 0;
        end
        if (i_enable) begin
            is_under_emitting <= 1;
            pulse_width_counter <= 0;
        end
        if (is_under_emitting) begin
            if (pulse_width_counter_plus_one == pulse_width) begin
                is_under_emitting <= 0;
            end else begin
                pulse_width_counter <= pulse_width_counter_plus_one;
            end
        end
    end

endmodule
