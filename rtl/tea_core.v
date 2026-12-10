`timescale 1ns / 1ps

module tea_core(
    input clk, reset, start, decrypt,
    input [63:0] data_in,
    input [127:0] key,

    output reg [63:0] data_out,
    output reg busy, done
);

parameter [31:0] DELTA = 32'h9E3779B9;
parameter [31:0] INITIAL_SUM = 32'hC6EF3720;

localparam IDLE   = 2'b00;
localparam RUN    = 2'b01;
localparam FINISH = 2'b10;

reg [1:0] state;

reg [31:0] v0, v1;
reg [31:0] k0, k1, k2, k3;
reg [31:0] sum;

reg [5:0] round_count;
reg decrypt_reg;

wire [31:0] v0_next;
wire [31:0] v1_next;
wire [31:0] sum_next;

tea_round R1(
    .v0(v0), .v1(v1),
    .k0(k0), .k1(k1), .k2(k2), .k3(k3),
    .sum(sum),
    .decrypt(decrypt_reg),
    .v0_next(v0_next),
    .v1_next(v1_next),
    .sum_next(sum_next)
);

always @(posedge clk or posedge reset) begin
    if (reset) begin
        state       <= IDLE;
        v0 <= 0; v1 <= 0;
        k0 <= 0; k1 <= 0; k2 <= 0; k3 <= 0;
        sum         <= 0;
        round_count <= 0;
        decrypt_reg <= 0;
        data_out    <= 0;
        busy        <= 0;
        done        <= 0;
    end
    else begin

    case(state)

    // IDLE STATE
    IDLE: begin

        busy <= 0;
        done <= 0;

        if(start) begin

            v0 <= data_in[63:32];
            v1 <= data_in[31:0];

            k0 <= key[127:96];
            k1 <= key[95:64];
            k2 <= key[63:32];
            k3 <= key[31:0];

            decrypt_reg <= decrypt;

            sum <= decrypt ? INITIAL_SUM : 32'd0;

            round_count <= 0;

            busy <= 1;
            state <= RUN;

        end
    end

    // RUN STATE
    RUN: begin

        busy <= 1;

        v0  <= v0_next;
        v1  <= v1_next;
        sum <= sum_next;

        if(round_count == 6'd31) begin
            data_out <= {v0_next, v1_next};
            state <= FINISH;
        end
        else begin
            round_count <= round_count + 1'b1;
        end
    end

    // FINISH STATE
    FINISH: begin

        busy <= 0;
        done <= 1;
        state <= IDLE;
    end

    default: begin
        state <= IDLE;
        busy <= 0;
        done <= 0;
    end

    endcase
end
end

endmodule
