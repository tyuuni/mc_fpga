
/**
    模块按时间窗口序列化输出脉冲, 但对脉冲的合理性是无知的, 合法性全由上层保证
    保留了i_config_period参数, 实际上对此模块没有影响, 上层需保证 i_config_period >= 2 * i_config_pulse_width
    上层需要保证:
        1. 每个i_config_period的最后一个时钟，pulse时钟处于无效状态
        2. 数据输入在i_config_period的最后一个时钟

    TODO: 未来可能需要动态的脉冲输出区间来确保更好的控制平滑度
*/
module Periodical_Pulse_Issuer (
    input i_config_clock,
    input i_config_data_ready,
    input [31:0] i_config_period,
    input [15:0] i_config_pulse_width,
    input i_config_positive_direction_voltage_polarity,
    input i_config_pulse_enabling_voltage_polarity,

    input i_sys_clock,
    input i_output_enable,
    input [15:0] i_pulses_to_emit,
    input i_is_positive_direction,

    output reg o_pulse,
    output reg o_direction,

    output [15:0] d_pulse_width,
    output d_positive_direction_voltage_polarity,
    output d_config_pulse_enabling_voltage_polarity,

    output d_is_under_emitting,
    output d_is_emitting_enabling_part,
    output [15:0] d_pulses_to_emit,
    output [15:0] d_emitted_pulses,
    output [15:0] d_pulse_width_counter
);
    // 配置
    reg [15:0] pulse_width;
    reg positive_direction_enabling_voltage_polarity;
    reg config_pulse_enabling_voltage_polarity;

    assign d_pulse_width = pulse_width;
    assign d_positive_direction_voltage_polarity = positive_direction_enabling_voltage_polarity;
    assign d_config_pulse_enabling_voltage_polarity = config_pulse_enabling_voltage_polarity;

    initial begin
        pulse_width <= 16'b1;
        o_pulse <= 1'b0;
        o_direction <= 1'b0;
        positive_direction_enabling_voltage_polarity <= 1'b0;
        config_pulse_enabling_voltage_polarity <= 1'b0;
    end

    always @(posedge i_config_clock) begin
        if (i_config_data_ready) begin
            pulse_width <= i_config_pulse_width;
            positive_direction_enabling_voltage_polarity <= i_config_positive_direction_voltage_polarity;
            config_pulse_enabling_voltage_polarity <= i_config_pulse_enabling_voltage_polarity;
        end
    end

    // 输出
    reg is_under_emitting;
    reg is_emitting_enabling_part;
    reg [15:0] pulses_to_emit;
    reg [15:0] emitted_pulses;
    reg [15:0] pulse_width_counter;

    assign d_is_under_emitting = is_under_emitting;
    assign d_is_emitting_enabling_part = is_emitting_enabling_part;
    assign d_pulses_to_emit = pulses_to_emit;
    assign d_emitted_pulses = emitted_pulses;
    assign d_pulse_width_counter = pulse_width_counter;

    initial begin
        is_under_emitting <= 1'b0;
        emitted_pulses <= 16'd0;
    end

    always @(posedge i_sys_clock) begin
        if (i_output_enable) begin
            if (i_pulses_to_emit != 16'd0) begin
                is_under_emitting <= 1'b1;
                is_emitting_enabling_part <= 1'b1;
                pulses_to_emit <= i_pulses_to_emit;
                emitted_pulses <= 16'd1;
                pulse_width_counter <= 16'd1;
                o_pulse <= config_pulse_enabling_voltage_polarity;
                o_direction <= i_is_positive_direction ? positive_direction_enabling_voltage_polarity : ~positive_direction_enabling_voltage_polarity;
            end else begin
                is_under_emitting <= 1'b0;
                o_pulse <= ~i_config_positive_direction_voltage_polarity;
            end
        end else begin
            if (is_under_emitting) begin
                if (pulse_width_counter == pulse_width) begin
                    if (~is_emitting_enabling_part && emitted_pulses == pulses_to_emit) begin
                        is_under_emitting <= 1'b0;
                        pulse_width_counter <= 16'd0;
                    end else begin
                        o_pulse <= ~o_pulse;
                        is_emitting_enabling_part <= ~is_emitting_enabling_part;
                        pulse_width_counter <= 16'd1;
                        if (~is_emitting_enabling_part) begin
                            emitted_pulses <= emitted_pulses + 1;
                        end
                    end
                end else begin
                    pulse_width_counter <= pulse_width_counter + 1;
                end
            end else begin
                o_pulse <= ~i_config_positive_direction_voltage_polarity;
            end
        end
    end

endmodule
