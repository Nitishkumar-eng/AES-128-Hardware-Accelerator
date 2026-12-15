`timescale 1ns/1ps
// Byte 4*c+r is state row r, column c, starting at the MSB.
module aes_round(
    input wire [127:0] state, round_key,
    input wire [7:0] rc,
    input wire last,
    output wire [127:0] next_state, next_key
);
    function automatic [7:0] xtime(input [7:0] v);
        xtime = {v[6:0],1'b0} ^ (8'h1b & {8{v[7]}});
    endfunction

    wire [31:0] rotated={round_key[23:0],round_key[31:24]};
    wire [31:0] substituted;
    wire [31:0] k0,k1,k2,k3;
    assign k0=round_key[127:96]^substituted^{rc,24'b0};
    assign k1=k0^round_key[95:64];
    assign k2=k1^round_key[63:32];
    assign k3=k2^round_key[31:0];
    assign next_key={k0,k1,k2,k3};

    genvar c,r;
    generate for(c=0;c<4;c=c+1) begin: column
        aes_sbox ks(rotated[8*c+:8],substituted[8*c+:8]);
        wire [7:0] a[0:3];
        wire [7:0] total=a[0]^a[1]^a[2]^a[3];
        for(r=0;r<4;r=r+1) begin: row
            localparam integer SRC=4*((c+r)%4)+r;
            localparam integer MSB=127-8*(4*c+r);
            aes_sbox sb(state[127-8*SRC-:8],a[r]);
            wire [7:0] mixed=a[r]^total^xtime(a[r]^a[(r+1)%4]);
            assign next_state[MSB-:8]=(last ? a[r] : mixed)^next_key[MSB-:8];
        end
    end endgenerate
endmodule
