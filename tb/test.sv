`timescale 1ns/1ps
module test;
    bit clk,reset=1,in_valid,out_ready;
    bit [127:0] plaintext,key;
    wire in_ready,out_valid;
    wire [127:0] ciphertext;
    `DUT dut(.*);
    always #5 clk=!clk;
    reg [383:0] vec[0:1285];
    integer cycle,sent,seen,stalls,start,prior,fd;
    bit [31:0] rng=32'hdeca2026;
    bit blocked;
    reg [127:0] held;
    initial begin #1000000; $fatal(1,"timeout"); end

    task automatic run(input integer count, input bit randomize_io);
        begin
            sent=0; seen=0; stalls=0; cycle=0; blocked=0;
            while(seen<count) begin
                rng=rng*1664525+1013904223;
                out_ready=!randomize_io || (rng[31:30]!=0 && cycle%67>=14);
                if(!in_valid && sent<count && (!randomize_io || rng[28])) begin
                    {key,plaintext}=vec[sent][383:128];
                    in_valid=1;
                end
                @(posedge clk);
                if(blocked && (out_valid!==1 || ciphertext!==held))
                    $fatal(1,"output changed while stalled");
                if(!randomize_io && cycle<35)
                    $fdisplay(fd,"%0d %b %b",cycle,in_valid && in_ready,out_valid && out_ready);
                if(in_valid && in_ready) begin
                    if(!randomize_io && cycle!=sent*`II) $fatal(1,"input interval");
                    sent=sent+1;
                end
                if(out_valid) begin
                    if(seen>=sent || ciphertext!==vec[seen][127:0])
                        $fatal(1,"ciphertext/order error block %0d at cycle %0d",seen,cycle);
                    if(out_ready) begin
                        if(!randomize_io && cycle!=11+seen*`II) $fatal(1,"output latency");
                        if(seen==0) start=cycle;
                        prior=cycle;
                        seen=seen+1;
                    end else stalls=stalls+1;
                end
                blocked=out_valid && !out_ready;
                held=ciphertext;
                if(in_valid && in_ready) begin
                    @(negedge clk);
                    in_valid=0;
                end else @(negedge clk);
                cycle=cycle+1;
            end
            if(sent!=count || (randomize_io && stalls==0)) $fatal(1,"missing stimulus");
            if(!randomize_io)
                $display("PASS stream blocks=%0d first_transfer=%0d last_transfer=%0d II=%0d",count,start,prior,`II);
            else $display("PASS randomized blocks=%0d stalled_output_cycles=%0d",count,stalls);
            out_ready=1;
            repeat(13) begin
                @(posedge clk);
                if(out_valid!==0) $fatal(1,"spurious response");
                @(negedge clk);
            end
        end
    endtask
    initial begin
        $readmemh("build/vectors.hex",vec);
        fd=$fopen(`EVENTS,"w");
        if(!fd) $fatal(1,"log");
        if($test$plusargs("trace")) begin
            $dumpfile(`TRACEFILE);
            $dumpvars(1,test);
        end
        repeat(3) @(negedge clk);
        reset=0;
        in_valid=1; {key,plaintext}=vec[0][383:128];
        repeat(14) @(negedge clk);
        if(out_valid!==1 || ciphertext!==vec[0][127:0]) $fatal(1,"blocked output");
        reset=1; in_valid=0;
        repeat(2) @(negedge clk);
        if(ciphertext!==0 || out_valid!==0) $fatal(1,"reset");
        reset=0; out_ready=1;
        repeat(12) begin
            @(negedge clk);
            if(out_valid!==0) $fatal(1,"reset drain");
        end
        $display("PASS reset discards pending and in-flight data");
        if($test$plusargs("power")) begin
            $dumpfile(`TRACEFILE);
            $dumpvars(0,dut);
        end
        run(32,0);
        if($test$plusargs("power")) $dumpoff;
        if(!$test$plusargs("short")) run(1286,1);
        $fclose(fd);
        $finish;
    end
endmodule
