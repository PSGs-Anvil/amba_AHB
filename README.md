# AHB-Lite burst transfers in Verilog

The easiest place to see how wrapping works is the write starting at `0x3C`. Four 32-bit words fit inside a 16-byte block. The first write lands at the last word of that block, so the next address goes back to `0x30`.

| Beat | HTRANS | HADDR | HWDATA in the following data phase |
| --- | --- | --- | --- |
| 1 | NONSEQ | 0x3C | 0x00002000 |
| 2 | SEQ | 0x30 | 0x00002001 |
| 3 | SEQ | 0x34 | 0x00002002 |
| 4 | SEQ | 0x38 | 0x00002003 |

## Vivado waveform

![AHB burst transfers with one wait cycle per beat](WAVEFORM.png)

At 368.5 ns, `HADDR` already shows `0x30` while `HWDATA` carries `0x2000` for the previous address, `0x3C`. The slave saves the accepted address so the write goes to the right word.

## Running the test

Add [ahb_master.v](ahb_master.v) and [slave_ahbyt.v](slave_ahbyt.v) as design sources in Vivado. Add [ahb_tb.v](ahb_tb.v) as a simulation source, set `ahb_tb` as the simulation top and choose **Run All**. The screenshot shows the first microsecond. Let the bench reach `$finish` for the final error count.

The bench writes and reads back SINGLE, INCR4, WRAP4, WRAP8 and INCR16 transfers. Set `WAIT_CYCLES` to 0 in the RAM instance to see a transfer complete on every clock after the first address.

This example uses aligned 32-bit words, a 1 KB RAM and an OKAY response. The master generates consecutive data values from `data_top`. Keep each burst within the RAM.

## Tutorial reference

[![ALL ABOUT VLSI explaining an eight-byte WRAP4 boundary](TUTORIAL.png)](https://www.youtube.com/watch?v=1or91qL6bds&t=2183s)

[ALL ABOUT VLSI, AHB wrap bursts, 36:23](https://www.youtube.com/watch?v=1or91qL6bds&t=2183s) · [AHB playlist](https://www.youtube.com/playlist?list=PLqPfWwayuBvNX_IQPBHGJn8YFkvI86lr9)

The lesson uses two bytes per beat. The same calculation gives a 16-byte boundary for the four-byte beats used here.
