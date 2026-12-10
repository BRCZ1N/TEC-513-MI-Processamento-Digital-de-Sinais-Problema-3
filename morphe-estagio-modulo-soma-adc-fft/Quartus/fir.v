// fir.v -- convolucao valida y[j] = soma_k h[k] * x[j+M-1-k], j = 0 .. N-M
// x, h e y em Q15.16. Mesmo aperto de mao start/done da soma e da FFT.
`timescale 1 ns / 1 ps
module fir #(
	parameter DATA_WIDTH = 32,
	parameter ADDR_X_BITS = 12, // 4096 amostras (x e y)
	parameter ADDR_H_BITS = 8, // 256 coeficientes
	parameter N_MAX = 4096,
	parameter M_MAX = 255
)(
	input wire clk,
	input wire reset_n,
	input wire start,
	output reg done,
	output reg busy,
	output reg err,
	input wire [31:0] n_samples, // do PIO fir_nsamples
	input wire [31:0] n_taps, // do PIO fir_ntaps
	
	// memoria de x (so leitura)
	input wire [DATA_WIDTH-1:0] x_sram_readdata,
	output wire [ADDR_X_BITS-1:0] x_sram_address,
	output wire x_sram_chipselect,
	output wire x_sram_clken,
	output wire x_sram_write,
	
	// memoria de h (so leitura)
	input wire [DATA_WIDTH-1:0] h_sram_readdata,
	output wire [ADDR_H_BITS-1:0] h_sram_address,
	output wire h_sram_chipselect,
	output wire h_sram_clken,
	output wire h_sram_write,
	
	// memoria de y (so escrita)
	output wire [ADDR_X_BITS-1:0] y_sram_address,
	output wire [DATA_WIDTH-1:0] y_sram_wdata,
	output wire y_sram_chipselect,
	output wire y_sram_clken,
	output wire y_sram_write
);
	localparam [3:0] S_IDLE = 4'd0, S_CHECK = 4'd1, S_ADDR = 4'd2, S_WAIT = 4'd3, S_MUL = 4'd4, S_ACC = 4'd5, S_WRITE = 4'd6, S_WR2 = 4'd7, S_DONE = 4'd8;

	reg [3:0] state;
	reg [12:0] j, k, m1, n_out; // saida corrente, coeficiente corrente, M-1, N-M+1
	reg [ADDR_X_BITS-1:0] x_addr, y_addr;
	reg [ADDR_H_BITS-1:0] h_addr;
	reg [DATA_WIDTH-1:0] y_data;
	reg y_wr;
	reg signed [63:0] acc, prod_r;
	
	// start dispara na borda de subida (como na soma)
	reg start_d;
	wire start_pulse = start & ~start_d;
	
	always @(posedge clk or negedge reset_n) begin
		if (!reset_n) start_d <= 1'b0;
		else start_d <= start;
	end
	
	// x e h: so leitura, sempre habilitadas; y: escrita quando y_wr = 1
	assign x_sram_address = x_addr;
	assign x_sram_chipselect = 1'b1;
	assign x_sram_clken = 1'b1;
	assign x_sram_write = 1'b0;
	assign h_sram_address = h_addr;
	assign h_sram_chipselect = 1'b1;
	assign h_sram_clken = 1'b1;
	assign h_sram_write = 1'b0;
	assign y_sram_address = y_addr;
	assign y_sram_wdata = y_data;
	assign y_sram_chipselect = 1'b1;
	assign y_sram_clken = 1'b1;
	assign y_sram_write = y_wr;
	
	// o nucleo da Parte A: produto Q15.16 x Q15.16 (64 bits)
	wire [63:0] prod;
	fir_core u_mac (.x(x_sram_readdata), .h(h_sram_readdata), .prod(prod), .y());
	
	// o acumulador volta a Q15.16, arredondado e saturado
	wire [31:0] y_sat;
	
	q1516_sat u_sat (.v(acc), .y(y_sat));
	
	always @(posedge clk or negedge reset_n) begin
		if (!reset_n) begin
			state <= S_IDLE; done <= 1'b0; busy <= 1'b0; err <= 1'b0;
			j <= 0; k <= 0; m1 <= 0; n_out <= 0;
			x_addr <= 0; h_addr <= 0; y_addr <= 0; y_data <= 0; y_wr <= 1'b0;
			acc <= 0; prod_r <= 0;
		end 
		else begin
			y_wr <= 1'b0;
			case (state)
				S_IDLE: begin
					done <= 1'b0;
					if (start_pulse) begin
						err <= 1'b0; busy <= 1'b1; state <= S_CHECK;
					end
				end
				
				S_CHECK: begin
					if (n_taps == 0 || n_taps > M_MAX || n_samples > N_MAX || n_samples < n_taps) begin
						err <= 1'b1; state <= S_DONE;
					end
					else begin
						m1 <= n_taps[12:0] - 13'd1;
						n_out <= n_samples[12:0] - n_taps[12:0] + 13'd1;
						j <= 0; k <= 0; acc <= 0;
						state <= S_ADDR;
					end
				end
				
				S_ADDR: begin
					x_addr <= j + m1 - k;
					h_addr <= k[ADDR_H_BITS-1:0];
					state <= S_WAIT;
				end
				
				S_WAIT: state <= S_MUL;
				
				S_MUL: begin
					prod_r <= prod;
					state <= S_ACC;
				end
				
				S_ACC: begin
					acc <= acc + prod_r;
					if (k == m1) state <= S_WRITE;
					else begin k <= k + 1'b1; state <= S_ADDR; end
				end
				
				S_WRITE: begin
					y_addr <= j[ADDR_X_BITS-1:0];
					y_data <= y_sat;
					y_wr <= 1'b1;
					state <= S_WR2;
				end
				
				S_WR2: begin
					if (j == n_out - 13'd1) state <= S_DONE;
					else begin
						j <= j + 1'b1; k <= 0; acc <= 0;
						state <= S_ADDR;
					end
				end
				
				// done fica em 1 ate o HPS baixar o start
				S_DONE: begin
					busy <= 1'b0;
					done <= 1'b1;
					if (!start) state <= S_IDLE;
				end
				
				default: state <= S_IDLE;
			endcase
		end
	end
endmodule		