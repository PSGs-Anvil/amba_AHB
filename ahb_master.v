`timescale 1ns/1ps

module ahb_master(
    input CLK_MASTER, RESET_MASTER, HREADY,
    input [31:0] addr_top, data_top,
    input write_top, enb, wrap_enb,
    input [4:0] beat_length,
    output reg [31:0] HADDR, HWDATA,
    output reg HWRITE,
    output [2:0] HSIZE,
    output reg [2:0] HBURST,
    output reg [1:0] HTRANS,
    output reg done
);

    localparam idle = 0, address = 1, last_data = 2;
    reg [1:0] present_state;
    reg [4:0] count;
    reg [31:0] data_internal, wrap_mask;
    wire [31:0] increment = HADDR + 4;
    wire [31:0] next_addr = (HADDR & ~wrap_mask) | (increment & wrap_mask);
    assign HSIZE = 3'b010;

    always @(posedge CLK_MASTER or posedge RESET_MASTER) begin
        if (RESET_MASTER) begin
            present_state <= idle;
            HTRANS <= 0;
            HBURST <= 0;
            HWRITE <= 0;
            HADDR <= 0;
            HWDATA <= 0;
            count <= 0;
            data_internal <= 0;
            wrap_mask <= 0;
            done <= 0;
        end
        else begin
            done <= 0;
            case (present_state)
                idle: if (enb && HREADY) begin
                    HADDR <= addr_top;
                    HWRITE <= write_top;
                    HTRANS <= 2'b10;
                    data_internal <= data_top;
                    count <= beat_length;
                    case (beat_length)
                        4:  HBURST <= wrap_enb ? 3'b010 : 3'b011;
                        8:  HBURST <= wrap_enb ? 3'b100 : 3'b101;
                        16: HBURST <= wrap_enb ? 3'b110 : 3'b111;
                        default: begin
                            HBURST <= 0;
                            count <= 1;
                        end
                    endcase
                    wrap_mask <= wrap_enb ? ({25'b0,beat_length,2'b00} - 1)
                                          : 32'hffffffff;
                    present_state <= address;
                end

                address: if (HREADY) begin
                    // Write data follows the accepted address by one phase.
                    HWDATA <= data_internal;
                    data_internal <= data_internal + 1;
                    count <= count - 1;
                    if (count == 1) begin
                        HTRANS <= 0;
                        present_state <= last_data;
                    end
                    else begin
                        HTRANS <= 2'b11;
                        HADDR <= next_addr;
                    end
                end

                last_data: if (HREADY) begin
                    done <= 1;
                    present_state <= idle;
                end
                default: present_state <= idle;
            endcase
        end
    end
endmodule
