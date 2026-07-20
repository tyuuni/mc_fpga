
module Multiply_Simulated #(
    parameter M = 15,
    parameter N = 9
) (
    input i_sys_clock,
    input i_input_ready,
    input [M - 1:0] i_multiplicand,
    input [N - 1:0] i_multiplier,
    output [M + N - 1:0] o_product,
    output [M + N - 1:0] o_product_plus_multiplicand,

    output d_is_under_work,
    output [M + N - 1:0] d_multiplicand,
    output [N - 1:0] d_multiplier
);
    reg [3:0] counter;

    reg is_under_work;

    always @(posedge i_sys_clock) begin
        if (i_input_ready) begin
            is_under_work <= 1;
        end else if (is_under_work && counter == 0) begin
            is_under_work <= 0;
        end
    end

    always @(posedge i_sys_clock) begin
        if (i_input_ready) begin
            counter <= N + 1;
        end
        if (is_under_work) begin
            counter <= counter - 1;
        end
    end


    reg [M + N - 1:0] multiplicand;

    always @(posedge i_sys_clock) begin
        if (i_input_ready) begin
            multiplicand[M+N-1:M] <= 0;
            multiplicand[M-1:0]   <= i_multiplicand;
        end else if (is_under_work) begin
            if (counter[3:1] == 0) begin
                multiplicand[M+N-1:M] <= 0;
                multiplicand[M-1:0]   <= i_multiplicand;
            end else begin
                multiplicand <= {multiplicand[M+N-2:0], 1'b0};
            end
        end
    end

    reg [N - 1:0] multiplier;

    always @(posedge i_sys_clock) begin
        if (i_input_ready) begin
            multiplier <= i_multiplier;
        end else if (is_under_work) begin
            multiplier <= {1'b0, multiplier[N-1:1]};
        end
    end

    reg [M + N - 1:0] product;
    assign o_product = product;

    wire [M + N - 1:0] sum;

    Adder adder (
        .DataA (multiplicand),
        .DataB (product),
        .Result(sum)
    );

    always @(posedge i_sys_clock) begin
        if (i_input_ready) begin
            product <= 0;
        end else if (is_under_work) begin
            if (multiplier[0]) begin
                product <= sum;
            end
        end
    end

    reg [M + N - 1:0] product_plus_multiplicand;
    assign o_product_plus_multiplicand = product_plus_multiplicand;

    always @(posedge i_sys_clock) begin
        product_plus_multiplicand <= sum;
    end

    assign d_is_under_work = is_under_work;
    assign d_multiplicand = multiplicand;
    assign d_multiplier = multiplier;
endmodule
