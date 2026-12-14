close all;
clear;
clc;
pkg load signal
[y,fs]=audioread('SinalRuidoso.wav');
printf("A frequência de amostragem é: %d Hz\n",fs)

% Pasta onde as imagens são salvas (uma imagem por figura)
pasta = 'Graficos';
if ~exist(pasta, 'dir')
  mkdir(pasta);
end

ts = 1/fs;
Ntotal = length(y);
tempo=(0:Ntotal-1)*ts;

fc = 3300;
M = 100;
wc = (2*pi*fc/fs);%Normalizada em relação a frequencia de amostragem
n = 0:M;

k = n - M/2;
h_ideal = sin(wc*k) ./ (pi*k);
h_ideal(k == 0) = wc/pi;

%sin(wc*n) / pi*n;
%Deslocando a Sinc então sin(wc*(n-M/2))/ pi*M/2

w_hanning  = 0.5  - 0.5*cos(2*pi*n/M);
w_hamming  = 0.54 - 0.46*cos(2*pi*n/M);
w_blackman = 0.42 - 0.5*cos(2*pi*n/M) + 0.08*cos(4*pi*n/M);

h_ret      = h_ideal;
h_hanning  = h_ideal .* w_hanning;
h_hamming  = h_ideal .* w_hamming;
h_blackman = h_ideal .* w_blackman;

[H_ret, f_filtro] = freqz(h_ret, 1, 4096, fs);
[H_hanning, f_filtro] = freqz(h_hanning, 1, 4096, fs);
[H_hamming, f_filtro] = freqz(h_hamming, 1, 4096, fs);
[H_blackman, f_filtro] = freqz(h_blackman, 1, 4096, fs);

% ---------------------------------------------------------------
% Filtragem (feita antes dos gráficos, para cada figura ficar sozinha)
x = y(:,1);                 % mono (ou mean(y,2))
x = x(:).';                 % vetor linha, igual ao h

filtrar = @(h) conv(h, x)(M/2+1 : M/2+Ntotal);   % compensa atraso M/2

fir_ret      = filtrar(h_ret);
fir_hanning  = filtrar(h_hanning);
fir_hamming  = filtrar(h_hamming);
fir_blackman = filtrar(h_blackman);

audiowrite('Filtrado_Retangular.wav', fir_ret(:), fs);
audiowrite('Filtrado_Hanning.wav', fir_hanning(:), fs);
audiowrite('Filtrado_Hamming.wav', fir_hamming(:), fs);
audiowrite('Filtrado_Blackman.wav', fir_blackman(:), fs);

f = (0:Ntotal-1)*(fs/Ntotal);

% ===============================================================
% FIGURAS: cada uma tem a sua janela, o seu gráfico e o seu arquivo
% ===============================================================
% ---------------------------------------------------------------
% Figura 1: sinal no tempo
fig1 = figure(1);
plot(tempo, y);
grid on;
ylim([-1 1])
xlabel('Tempo (s)');
ylabel('Amplitude');
title('Sinal de áudio ruidoso');
print(fig1, fullfile(pasta, '01_Sinal_ruidoso_tempo.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 2: resposta ao impulso - Retangular
fig2 = figure(2);
plot(n, h_ret);
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Retangular');
print(fig2, fullfile(pasta, '02_Retangular_resposta_impulso.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 3: resposta em frequência (linear) - Retangular
fig3 = figure(3);
plot(f_filtro, abs(H_ret));
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Retangular');
print(fig3, fullfile(pasta, '03_Retangular_magnitude.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 4: resposta em frequência (dB) - Retangular
fig4 = figure(4);
plot(f_filtro, 20*log10(abs(H_ret)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência (dB) - FIR Retangular');
print(fig4, fullfile(pasta, '04_Retangular_magnitude_dB.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 5: resposta ao impulso - Hanning
fig5 = figure(5);
plot(n, h_hanning);
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Hanning');
print(fig5, fullfile(pasta, '05_Hanning_resposta_impulso.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 6: resposta em frequência (linear) - Hanning
fig6 = figure(6);
plot(f_filtro, abs(H_hanning));
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Hanning');
print(fig6, fullfile(pasta, '06_Hanning_magnitude.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 7: resposta em frequência (dB) - Hanning
fig7 = figure(7);
plot(f_filtro, 20*log10(abs(H_hanning)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência (dB) - FIR Hanning');
print(fig7, fullfile(pasta, '07_Hanning_magnitude_dB.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 8: resposta ao impulso - Hamming
fig8 = figure(8);
plot(n, h_hamming);
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Hamming');
print(fig8, fullfile(pasta, '08_Hamming_resposta_impulso.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 9: resposta em frequência (linear) - Hamming
fig9 = figure(9);
plot(f_filtro, abs(H_hamming));
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Hamming');
print(fig9, fullfile(pasta, '09_Hamming_magnitude.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 10: resposta em frequência (dB) - Hamming
fig10 = figure(10);
plot(f_filtro, 20*log10(abs(H_hamming)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência (dB) - FIR Hamming');
print(fig10, fullfile(pasta, '10_Hamming_magnitude_dB.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 11: resposta ao impulso - Blackman
fig11 = figure(11);
plot(n, h_blackman);
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Blackman');
print(fig11, fullfile(pasta, '11_Blackman_resposta_impulso.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 12: resposta em frequência (linear) - Blackman
fig12 = figure(12);
plot(f_filtro, abs(H_blackman));
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Blackman');
print(fig12, fullfile(pasta, '12_Blackman_magnitude.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 13: resposta em frequência (dB) - Blackman
fig13 = figure(13);
plot(f_filtro, 20*log10(abs(H_blackman)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência (dB) - FIR Blackman');
print(fig13, fullfile(pasta, '13_Blackman_magnitude_dB.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 14: espectro filtrado - Retangular
fig14 = figure(14);
plot(f, abs(fft(fir_ret)));
xlim([0 fs/2]);
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title(sprintf('Espectro filtrado - Retangular (fc = %d Hz)', fc));
print(fig14, fullfile(pasta, '14_Retangular_espectro_filtrado.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 15: espectro filtrado - Hanning
fig15 = figure(15);
plot(f, abs(fft(fir_hanning)));
xlim([0 fs/2]);
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title(sprintf('Espectro filtrado - Hanning (fc = %d Hz)', fc));
print(fig15, fullfile(pasta, '15_Hanning_espectro_filtrado.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 16: espectro filtrado - Hamming
fig16 = figure(16);
plot(f, abs(fft(fir_hamming)));
xlim([0 fs/2]);
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title(sprintf('Espectro filtrado - Hamming (fc = %d Hz)', fc));
print(fig16, fullfile(pasta, '16_Hamming_espectro_filtrado.png'), '-dpng');

% ---------------------------------------------------------------
% Figura 17: espectro filtrado - Blackman
fig17 = figure(17);
plot(f, abs(fft(fir_blackman)));
xlim([0 fs/2]);
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title(sprintf('Espectro filtrado - Blackman (fc = %d Hz)', fc));
print(fig17, fullfile(pasta, '17_Blackman_espectro_filtrado.png'), '-dpng');

% ###############################################################
% ANÁLISE DOS TRECHOS DO SINAL (sinal completo, ruído no final), com o MESMO filtro projetado por janelamento
% acima (sem fir1)
% ###############################################################

% Escolha aqui qual das quatro janelas usar nos trechos
h_trechos    = h_hamming;
nome_janela  = 'Hamming';

% Filtra um sinal qualquer com h e compensa o atraso de M/2 amostras
filtrar_sinal = @(h, s) conv(h, s)(M/2+1 : M/2+length(s));

% ===============================================================
% Trecho: Sinal Ruidoso Completo (SinalRuidoso.wav)
% ===============================================================
[y_completo, fs_completo] = audioread('SinalRuidoso.wav');
printf('\nArquivo: SinalRuidoso.wav\n');
printf('Frequencia de amostragem: %d Hz\n', fs_completo);
y_completo = y_completo(:,1).';            % mono, vetor linha
N_completo = length(y_completo);
tempo_completo = (0:N_completo-1)/fs_completo;
f_completo = (0:N_completo-1)*(fs_completo/N_completo);
filtrado_completo = filtrar_sinal(h_trechos, y_completo);
audiowrite('SinalRuidoso_Filtrado.wav', filtrado_completo(:), fs_completo);
printf('Audio filtrado salvo: SinalRuidoso_Filtrado.wav\n');

% ---------------------------------------------------------------
% Figura 18: sinal no tempo - Sinal Ruidoso Completo
fig18 = figure(18);
plot(tempo_completo, y_completo);
grid on;
xlabel('Tempo (s)');
ylabel('Amplitude');
title('Sinal de audio - Sinal Ruidoso Completo');
print(fig18, fullfile(pasta, '18_SinalRuidoso_Tempo.png'), '-dpng', '-r300');

% ---------------------------------------------------------------
% Figura 19: espectro original - Sinal Ruidoso Completo
fig19 = figure(19);
plot(f_completo, abs(fft(y_completo)));
xlim([0 fs_completo/2]);
grid on;
xlabel('Frequencia (Hz)');
ylabel('Magnitude');
title('Espectro original - Sinal Ruidoso Completo');
print(fig19, fullfile(pasta, '19_SinalRuidoso_FFT.png'), '-dpng', '-r300');

% ---------------------------------------------------------------
% Figura 20: espectro filtrado - Sinal Ruidoso Completo
fig20 = figure(20);
plot(f_completo, abs(fft(filtrado_completo)));
xlim([0 fs_completo/2]);
grid on;
xlabel('Frequencia (Hz)');
ylabel('Magnitude');
title(sprintf('Espectro filtrado (%s) - Sinal Ruidoso Completo', nome_janela));
print(fig20, fullfile(pasta, '20_SinalRuidoso_FFT_Filtrado.png'), '-dpng', '-r300');

% ===============================================================
% Trecho: Ruido no Final (SinalRuidoso_Ruido_Final.wav)
% ===============================================================
[y_final, fs_final] = audioread('SinalRuidoso_Ruido_Final.wav');
printf('\nArquivo: SinalRuidoso_Ruido_Final.wav\n');
printf('Frequencia de amostragem: %d Hz\n', fs_final);
y_final = y_final(:,1).';
N_final = length(y_final);
tempo_final = (0:N_final-1)/fs_final;
f_final = (0:N_final-1)*(fs_final/N_final);
filtrado_final = filtrar_sinal(h_trechos, y_final);
audiowrite('SinalRuidoso_Ruido_Final_Filtrado.wav', filtrado_final(:), fs_final);
printf('Audio filtrado salvo: SinalRuidoso_Ruido_Final_Filtrado.wav\n');

% ---------------------------------------------------------------
% Figura 21: sinal no tempo - Ruido no Final
fig21 = figure(21);
plot(tempo_final, y_final);
grid on;
xlabel('Tempo (s)');
ylabel('Amplitude');
title('Sinal de audio - Ruido no Final');
print(fig21, fullfile(pasta, '21_SinalRuidoso_Ruido_Final_Tempo.png'), '-dpng', '-r300');

% ---------------------------------------------------------------
% Figura 22: espectro original - Ruido no Final
fig22 = figure(22);
plot(f_final, abs(fft(y_final)));
xlim([0 fs_final/2]);
grid on;
xlabel('Frequencia (Hz)');
ylabel('Magnitude');
title('Espectro original - Ruido no Final');
print(fig22, fullfile(pasta, '22_SinalRuidoso_Ruido_Final_FFT.png'), '-dpng', '-r300');

% ---------------------------------------------------------------
% Figura 23: espectro filtrado - Ruido no Final
fig23 = figure(23);
plot(f_final, abs(fft(filtrado_final)));
xlim([0 fs_final/2]);
grid on;
xlabel('Frequencia (Hz)');
ylabel('Magnitude');
title(sprintf('Espectro filtrado (%s) - Ruido no Final', nome_janela));
print(fig23, fullfile(pasta, '23_SinalRuidoso_Ruido_Final_FFT_Filtrado.png'), '-dpng', '-r300');

printf("\n23 figuras salvas na pasta %s\n", pasta);
