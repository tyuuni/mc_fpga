
module top(
    input wire clk, reset, d,
    output reg q
);

always @(posedge clk, posedge reset)
begin
    if (reset ==  1) 
        q = 0;
    else
        q = d;
end

endmodule