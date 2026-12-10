`timescale 1ns / 1ps

module tea_round(
    input [31:0] v0, v1,
    input [31:0] k0, k1, k2, k3,
    input [31:0] sum,
    input decrypt,
    output reg [31:0] v0_next,
    output reg [31:0] v1_next,
    output reg [31:0] sum_next
);

parameter [31:0] DELTA = 32'h9E3779B9;

reg [31:0] temp0, temp1;

always @(*) begin
    temp0    = 32'd0;
    temp1    = 32'd0;
    v0_next  = 32'd0;
    v1_next  = 32'd0;
    sum_next = sum;

    if (!decrypt) begin
        // Add DELTA first and use the new sum for both halves.
        sum_next = sum + DELTA;
        temp0 = v0 + (((v1 << 4) + k0) ^ (v1 + sum_next) ^ ((v1 >> 5) + k1));
        temp1 = v1 + (((temp0 << 4) + k2) ^ (temp0 + sum_next) ^ ((temp0 >> 5) + k3));
    end
    else begin
        // Use the current sum for both halves before subtracting DELTA.
        temp1 = v1 - (((v0 << 4) + k2) ^ (v0 + sum) ^ ((v0 >> 5) + k3));
        temp0 = v0 - (((temp1 << 4) + k0) ^ (temp1 + sum) ^ ((temp1 >> 5) + k1));
        sum_next = sum - DELTA;
    end

    v0_next = temp0;
    v1_next = temp1;
end

endmodule
