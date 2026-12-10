`timescale 1ns / 1ps

module tea_top(
    input clk,
    input reset,
    input start,
    input mode,

    input [63:0] data_in,
    input [127:0] key,

    output [63:0] data_out,
    output busy,
    output done
);

tea_core U1(

    .clk(clk),
    .reset(reset),
    .start(start),
    .decrypt(mode),

    .data_in(data_in),
    .key(key),

    .data_out(data_out),
    .busy(busy),
    .done(done)

);

endmodule
