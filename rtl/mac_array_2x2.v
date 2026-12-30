//======================================================================
// Module: mac_array_2x2
// Description: 2x2 parallel MAC array (4 MACs active simultaneously).
//======================================================================
module mac_array_2x2 (
    input  wire                clk,
    input  wire                rst,
    input  wire                en,
    input  wire                clear_acc,
    input  wire                mode,
    input  wire signed [15:0]  a0, a1,
    input  wire signed [15:0]  b0, b1,
    output wire signed [31:0]  c00, c01,
    output wire signed [31:0]  c10, c11
);

    mac_unit u_mac00 (.clk(clk), .rst(rst), .en(en), .clear_acc(clear_acc), .mode(mode), .a_in(a0), .b_in(b0), .acc_out(c00));
    mac_unit u_mac01 (.clk(clk), .rst(rst), .en(en), .clear_acc(clear_acc), .mode(mode), .a_in(a0), .b_in(b1), .acc_out(c01));
    mac_unit u_mac10 (.clk(clk), .rst(rst), .en(en), .clear_acc(clear_acc), .mode(mode), .a_in(a1), .b_in(b0), .acc_out(c10));
    mac_unit u_mac11 (.clk(clk), .rst(rst), .en(en), .clear_acc(clear_acc), .mode(mode), .a_in(a1), .b_in(b1), .acc_out(c11));

endmodule
