
module Pulse_Counter_V1_1 (
    input i_sys_clock,
    input i_reset,
    input i_clear,
    input i_enable_pulse,
    input i_in_positive_direction,

    input i_record_current,

    output [19:0] o_positive_count,
    output [19:0] o_negative_count,

    output [19:0] o_recorded_positive_count,
    output [19:0] o_recorded_negative_count
);

    reg [19:0] positive_count;
    reg [19:0] negative_count;

    assign o_positive_count = {12'd0, positive_count};
    assign o_negative_count = {12'd0, negative_count};

    wire [19:0] positive_count_plus_one;

    Adder adder1 (
        .DataA (positive_count),
        .DataB (1),
        .Result(positive_count_plus_one)
    );

    always @(posedge i_sys_clock) begin
        if (i_clear) begin
            positive_count <= 0;
        end
        if (i_enable_pulse && i_in_positive_direction) begin
            positive_count <= positive_count_plus_one;
        end
    end

    wire [19:0] negative_count_plus_one;

    Adder adder2 (
        .DataA (negative_count),
        .DataB (1),
        .Result(negative_count_plus_one)
    );

    always @(posedge i_sys_clock) begin
        if (i_clear) begin
            negative_count <= 0;
        end
        if (i_enable_pulse && !i_in_positive_direction) begin
            negative_count <= negative_count_plus_one;
        end
    end

    reg [19:0] recorded_positive_count;
    assign o_recorded_positive_count = recorded_positive_count;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear) begin
            recorded_positive_count <= 0;
        end
        if (i_record_current) begin
            recorded_positive_count <= positive_count;
        end
    end

    reg [19:0] recorded_negative_count;
    assign o_recorded_negative_count = recorded_negative_count;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear) begin
            recorded_negative_count <= 0;
        end
        if (i_record_current) begin
            recorded_negative_count <= negative_count;
        end
    end

endmodule
