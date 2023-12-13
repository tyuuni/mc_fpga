
module Pulse_Counter_V1_1 (
    input i_sys_clock,
    input i_reset,
    input i_clear,
    input i_enable_pulse,
    input i_reverse_direction,

    input i_record_current,

    output [19:0] o_positive_count,
    output [19:0] o_negative_count,

    output [19:0] o_recorded_positive_count,
    output [19:0] o_recorded_negative_count
);
    reg is_positive;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear) begin
            is_positive <= 1;
        end
        if (i_reverse_direction) begin
            is_positive <= !is_positive;
        end
    end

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

    wire [19:0] negative_count_plus_one;

    Adder adder2 (
        .DataA (negative_count),
        .DataB (1),
        .Result(negative_count_plus_one)
    );

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear) begin
            positive_count <= 0;
            negative_count <= 0;
        end
        if (i_enable_pulse) begin
            if (is_positive) begin
                positive_count <= positive_count_plus_one;
            end else begin
                negative_count <= negative_count_plus_one;
            end
        end
    end

    reg [19:0] recorded_positive_count;
    assign o_recorded_positive_count = recorded_positive_count;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear) begin
            recorded_positive_count <= 0;
        end
        if (i_record_current) begin
            recorded_positive_count <= negative_count;
        end
    end

    reg [19:0] recorded_negative_count;
    assign o_recorded_negative_count = recorded_negative_count;

    always @(posedge i_sys_clock) begin
        if (i_reset || i_clear) begin
            recorded_negative_count <= 0;
        end
        if (i_record_current) begin
            recorded_negative_count <= positive_count;
        end
    end

endmodule
