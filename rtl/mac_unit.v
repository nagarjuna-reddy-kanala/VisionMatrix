//======================================================================
// Module: mac_unit
// Description: Single signed INT8/INT16 Multiply-Accumulate (MAC) unit
//              with a 32-bit signed accumulator.
//======================================================================
module mac_unit (
    input  wire                clk,
    input  wire                rst,        // Synchronous active-high reset
    input  wire                en,         // Compute enable
    input  wire                clear_acc,  // 1: start fresh (load prod), 0: accumulate
    input  wire                mode,       // 0: INT8, 1: INT16
    input  wire signed [15:0]  a_in,
    input  wire signed [15:0]  b_in,
    output reg  signed [31:0]  acc_out
);

    wire signed [15:0] op_a = mode ? a_in : {{8{a_in[7]}}, a_in[7:0]};
    wire signed [15:0] op_b = mode ? b_in : {{8{b_in[7]}}, b_in[7:0]};
    wire signed [31:0] prod = op_a * op_b;

    always @(posedge clk) begin
        if (rst) begin
            acc_out <= 32'sd0;
        end else if (en) begin
            if (clear_acc)
                acc_out <= prod;
            else
                acc_out <= acc_out + prod;
        end
    end

endmodule
