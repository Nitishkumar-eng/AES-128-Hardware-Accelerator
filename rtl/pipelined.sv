`timescale 1ns/1ps
module pipelined(
    input wire clk,reset,in_valid,out_ready,
    input wire [127:0] plaintext,key,
    output wire in_ready,out_valid,
    output wire [127:0] ciphertext
);
    localparam [79:0] RCON=80'h361b8040201008040201;
    reg [127:0] state[0:10],rk[0:10];
    reg [10:0] valid;
    wire advance=!valid[10] || out_ready;
    assign in_ready=!reset && advance;
    assign out_valid=!reset && valid[10];
    assign ciphertext=state[10];
    always @(posedge clk) begin
        if(reset) begin
            valid<=0; state[0]<=0; rk[0]<=0;
        end else if(advance) begin
            valid<={valid[9:0],in_valid};
            state[0]<=in_valid ? plaintext^key : 0;
            rk[0]<=in_valid ? key : 0;
        end
    end
    genvar s;
    generate for(s=1;s<=10;s=s+1) begin: stage
        wire [127:0] ns,nk;
        aes_round unit_round(state[s-1],rk[s-1],RCON[8*(s-1)+:8],s==10,ns,nk);
        always @(posedge clk) begin
            if(reset) begin
                state[s]<=0; rk[s]<=0;
            end else if(advance) begin
                state[s]<=valid[s-1] ? ns : 0;
                rk[s]<=valid[s-1] ? nk : 0;
            end
        end
    end endgenerate
endmodule
