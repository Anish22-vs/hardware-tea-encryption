`timescale 1ns / 1ps

module tea_testbench;

reg clk, reset, start, mode;
reg [63:0] data_in;
reg [127:0] key;

wire [63:0] data_out;
wire busy, done;

tea_top DUT(
    .clk(clk), .reset(reset), .start(start), .mode(mode),
    .data_in(data_in), .key(key),
    .data_out(data_out), .busy(busy), .done(done)
);

initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

initial begin
    reset = 1; start = 0; mode = 0;
    data_in = 64'h0;
    key     = 128'h0;
    #20;
    reset = 0;
    #20;

    $display("--------------------------------");
    $display("TEA ENCRYPTION TEST");
    $display("--------------------------------");
    mode = 0;
    @(negedge clk); start = 1;
    @(negedge clk); start = 0;
    wait(done == 1);
    #1;
    $display("Plaintext  = %h", data_in);
    $display("Ciphertext = %h", data_out);
    if (data_out == 64'h41EA3A0A94BAA940)
        $display("ENCRYPTION PASSED");
    else
        $display("ENCRYPTION FAILED");

    $display("--------------------------------");
    $display("TEA DECRYPTION TEST");
    $display("--------------------------------");
    data_in = data_out;
    mode = 1;
    @(negedge clk); start = 1;
    @(negedge clk); start = 0;
    wait(done == 1);
    #1;
    $display("Ciphertext = %h", data_in);
    $display("Recovered  = %h", data_out);
    if (data_out == 64'h0)
        $display("DECRYPTION PASSED");
    else
        $display("DECRYPTION FAILED");

    $display("--------------------------------");
    $display("SIMULATION COMPLETED");
    $display("--------------------------------");
    #20;
    $finish;
end

initial begin
    $monitor("Time=%0t | Start=%b | Mode=%b | Busy=%b | Done=%b | Output=%h",
             $time, start, mode, busy, done, data_out);
end

endmodule
