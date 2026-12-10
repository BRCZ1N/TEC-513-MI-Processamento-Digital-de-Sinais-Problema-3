// 64 bits (32 de fracao) -> Q15.16 de 32 bits, arredondado e saturado
module q1516_sat (
input wire signed [63:0] v,
output wire [31:0] y
);
	localparam signed [63:0] MAXV = 64'sh000000007FFFFFFF; // 2^31 - 1
	localparam signed [63:0] MINV = 64'shFFFFFFFF80000000; // -2^31
	
	// soma meio LSB (2^15) e desloca 16 bits com sinal: arredondamento
	wire signed [63:0] r = (v + 64'sd32768) >>> 16;
	assign y = (r > MAXV) ? MAXV[31:0] : (r < MINV) ? MINV[31:0] : r[31:0];

endmodule