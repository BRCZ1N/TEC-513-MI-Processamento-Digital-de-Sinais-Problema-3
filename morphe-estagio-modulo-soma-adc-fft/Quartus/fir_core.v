//O nucleo aritmetico do FIR: prod = x * h (Q15.16 x Q15.16)
module fir_core (
	input wire [31:0] x, // amostra, Q15.16
	input wire [31:0] h, // coeficiente, Q15.16
	output wire [63:0] prod, // produto completo, 32 bits de fracao
	output wire [31:0] y // prod arredondado e saturado, Q15.16 (teste)
);
	wire signed [31:0] xs = x;
	wire signed [31:0] hs = h;
	
	// o contexto de 64 bits estende o sinal dos dois operandos antes de multiplicar
	assign prod = xs * hs;
	
	q1516_sat u_sat (.v(prod), .y(y));
endmodule