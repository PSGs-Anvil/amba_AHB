`timescale 1ns/1ps

module slave_ahbyt #(parameter WAIT_CYCLES = 1)(
    input HCLK, HRESET,
    input [31:0] HADDR,
    input [1:0] HTRANS,
    input HWRITE,
    input [31:0] HWDATA,
    output HREADY, HRESP,
    output [31:0] HRDATA
);
    reg [31:0] mem [0:255];
    reg [7:0] addr_internal;
    reg hwrite_internal, valid;
    integer delay_count;

    assign HREADY = delay_count == 0;
    assign HRESP = 1'b0;
    assign HRDATA = valid && !hwrite_internal ? mem[addr_internal] : 0;

    always @(posedge HCLK or posedge HRESET) begin
        if (HRESET) begin
            valid <= 0;
            delay_count <= 0;
            addr_internal <= 0;
            hwrite_internal <= 0;
        end
        else if (HREADY) begin
            valid <= HTRANS[1];
            if (HTRANS[1]) begin
                addr_internal <= HADDR[9:2];
                hwrite_internal <= HWRITE;
                delay_count <= WAIT_CYCLES;
            end
        end
        else
            delay_count <= delay_count - 1;
    end

    always @(posedge HCLK)
        if (!HRESET && valid && HREADY && hwrite_internal)
            mem[addr_internal] <= HWDATA;
endmodule
