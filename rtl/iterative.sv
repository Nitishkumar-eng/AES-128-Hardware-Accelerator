`timescale 1ns/1ps
module iterative(
    input wire clk,reset,in_valid,out_ready,
    input wire [127:0] plaintext,key,
    output wire in_ready,out_valid,
    output wire [127:0] ciphertext
);
    reg [127:0] state,round_key,result;
    reg [7:0] rc;
    reg [3:0] round_num;
    reg valid;
    wire [127:0] ns,nk;
    wire last=round_num==10;
    wire room=!valid || out_ready;
    aes_round datapath(state,round_key,rc,last,ns,nk);
    assign in_ready=!reset && (round_num==0 || (last && room));
    assign out_valid=!reset && valid;
    assign ciphertext=result;
    always @(posedge clk) begin
        if(reset) begin
            round_num<=0; state<=0; round_key<=0; rc<=0; valid<=0; result<=0;
        end else begin
            if(out_ready) valid<=0;
            if(last && room) begin
                result<=ns;
                valid<=1;
            end
            // Refill on the same edge that posts the previous ciphertext.
            if(in_ready && in_valid) begin
                state<=plaintext^key;
                round_key<=key;
                rc<=1;
                round_num<=1;
            end else if(last && room) begin
                state<=0; round_key<=0; rc<=0; round_num<=0;
            end else if(round_num!=0 && !last) begin
                state<=ns; round_key<=nk;
                rc<={rc[6:0],1'b0}^(rc[7] ? 8'h1b : 8'h00);
                round_num<=round_num+1'b1;
            end
        end
    end
endmodule
