`timescale 1ns/1ps

module ahb_tb;
    reg CLK_MASTER, RESET_MASTER, write_top, enb, wrap_enb;
    reg [31:0] addr_top, data_top;
    reg [4:0] beat_length;
    wire HREADY, HRESP, HWRITE, done;
    wire [31:0] HADDR, HWDATA, HRDATA;
    wire [2:0] HSIZE, HBURST;
    wire [1:0] HTRANS;
    integer errors;

    ahb_master dut(CLK_MASTER, RESET_MASTER, HREADY, addr_top, data_top,
                   write_top, enb, wrap_enb, beat_length, HADDR, HWDATA,
                   HWRITE, HSIZE, HBURST, HTRANS, done);

    slave_ahbyt #(.WAIT_CYCLES(1)) ram(CLK_MASTER, RESET_MASTER, HADDR,
                     HTRANS, HWRITE, HWDATA, HREADY, HRESP, HRDATA);

    always #5 CLK_MASTER = ~CLK_MASTER;

    task burst;
        input wr, wrap;
        input [4:0] beats;
        input [31:0] start_addr, first_data;
        integer n;
        reg [31:0] expected_addr, base;
        begin
            @(negedge CLK_MASTER);
            addr_top = start_addr;
            data_top = wr ? first_data : 0;
            write_top = wr;
            beat_length = beats;
            wrap_enb = wrap;
            enb = 1;
            @(negedge CLK_MASTER);
            enb = 0;
            n = 0;
            expected_addr = start_addr;
            base = (start_addr / (beats * 4)) * (beats * 4);

            while (n <= beats) begin
                @(posedge CLK_MASTER);
                if (HREADY) begin
                    if (n < beats) begin
                        if (HADDR !== expected_addr || HWRITE !== wr ||
                            HTRANS !== (n == 0 ? 2'b10 : 2'b11) ||
                            HSIZE !== 3'b010) begin
                            $display("Address mismatch beat %0d at %h", n, HADDR);
                            errors = errors + 1;
                        end
                        expected_addr = expected_addr + 4;
                        if (wrap && expected_addr == base + beats * 4)
                            expected_addr = base;
                    end
                    else if (HTRANS !== 0)
                        errors = errors + 1;

                    if (n > 0 && (HRESP !== 0 ||
                        (wr ? HWDATA : HRDATA) !== (first_data + n - 1))) begin
                        $display("Data mismatch beat %0d", n);
                        errors = errors + 1;
                    end
                    n = n + 1;
                end
            end
            @(negedge CLK_MASTER);
            if (done !== 1)
                errors = errors + 1;
        end
    endtask

    initial begin
        #10000;
        $display("AHB timeout");
        $finish;
    end

    initial begin
        {CLK_MASTER,write_top,enb,wrap_enb,addr_top,data_top,beat_length} = 0;
        RESET_MASTER = 1;
        errors = 0;
        #20 RESET_MASTER = 0;
        burst(1, 0, 1, 32'h00, 32'h12341234);
        burst(0, 0, 1, 32'h00, 32'h12341234);
        burst(1, 0, 4, 32'h10, 32'h1000);
        burst(0, 0, 4, 32'h10, 32'h1000);
        burst(1, 1, 4, 32'h3c, 32'h2000);
        burst(0, 1, 4, 32'h3c, 32'h2000);
        burst(1, 1, 8, 32'h58, 32'h3000);
        burst(0, 1, 8, 32'h58, 32'h3000);
        burst(1, 0, 16, 32'h80, 32'h4000);
        burst(0, 0, 16, 32'h80, 32'h4000);
        $display("AHB errors = %0d", errors);
        $finish;
    end
endmodule
