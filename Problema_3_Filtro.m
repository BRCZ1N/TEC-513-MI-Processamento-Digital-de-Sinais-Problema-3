close all;
clear;
clc;
pkg load signal
[y,fs]=audioread('SinalRuidoso.wav');
printf("A frequência de amostragem é: %d Hz",fs)

ts = 1/fs;
Ntotal = length(y);
tempo=(0:Ntotal-1)*ts;

figure(1)
plot(tempo,y);
xlabel('Tempo (s)');
ylabel('Amplitude');
title('Sinal de áudio ruidoso');
grid on;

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

figure(2)
subplot(3, 1, 1)
plot(n, h_ret);
hold on;
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Retangular');

subplot(3, 1, 2)
plot(f_filtro, abs(H_ret));
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Retangular');

subplot(3, 1, 3)
plot(f_filtro, 20*log10(abs(H_ret)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Retangular');

figure(3)
subplot(3, 1, 1)
plot(n, h_hanning);
hold on;
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Hanning');

subplot(3, 1, 2)
plot(f_filtro, abs(H_hanning));
hold on;
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Hanning');

subplot(3, 1, 3)
plot(f_filtro, 20*log10(abs(H_hanning)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Hanning');

figure(4)
subplot(3, 1, 1)
plot(n, h_hamming);
hold on;
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Hamming');

subplot(3, 1, 2)
plot(f_filtro, abs(H_hamming));
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Hamming');

subplot(3, 1, 3)
plot(f_filtro, 20*log10(abs(H_hamming)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Hamming');

figure(5)
subplot(3, 1, 1)
plot(n, h_blackman);
hold on;
grid on;
xlabel('n');
ylabel('h[n]');
title('Resposta ao impulso - FIR Blackman');

subplot(3, 1, 2)
plot(f_filtro, abs(H_blackman));
grid on;
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Resposta em frequência - FIR Blackman');

subplot(3, 1, 3)
plot(f_filtro, 20*log10(abs(H_blackman)));
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Blackman');

x = y(:,1);                 % mono (ou mean(y,2))
x = x(:).';                 % vetor linha, igual ao h

filtrar = @(h) conv(h, x)(M/2+1 : M/2+Ntotal);   % compensa atraso M/2

fir_ret      = filtrar(h_ret);
fir_hanning  = filtrar(h_hanning);
fir_hamming  = filtrar(h_hamming);
fir_blackman = filtrar(h_blackman);

f = (0:Ntotal-1)*(fs/Ntotal);
sinais  = {fir_ret, fir_hanning, fir_hamming, fir_blackman};
nomes   = {'Retangular', 'Hanning', 'Hamming', 'Blackman'};

figure(6)
for i = 1:4
  subplot(4,1,i)
  plot(f, abs(fft(sinais{i})));
  xlim([0 fs/2]); grid on;
  xlabel('Frequência (Hz)'); ylabel('Magnitude');
  title(sprintf('Espectro filtrado - %s (fc = %d Hz)', nomes{i}, fc));
  audiowrite(sprintf('Filtrado_%s.wav', nomes{i}), sinais{i}(:), fs);
endfor



%figure(4)
%plot(f,abs(sinalRuidosoFiltrado));
%xlabel('Frequência (Hz)');
%ylabel('Magnitude');
%title(sprintf("Espectro do sinal ruidoso filtrado em frequência de corte: %d Hz",fc));
%grid on;
%xlim([0 fs/2]);

%audiowrite('SinalRuidosoFiltrado.wav',sinalRuidosoFiltrado,fs);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%Testando janelamentos





