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

Y = fft(y);

f = (0:Ntotal-1)*(fs/Ntotal);

figure(2)
plot(f,abs(Y));
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title('Espectro do sinal ruidoso');
grid on;
xlim([0 fs/2]);

fc = 300;
M = 100;
wc = (2*pi*fc/fs);
n = 0:M;

h_ret = wc/pi * sinc(wc*n/pi);
h_hanning = wc/pi * sinc(wc*n/pi).*(1/2 - 1/2*cos(2*pi*n/M));
h_hamming = wc/pi * sinc(wc*n/pi).*(0.54 - 0.46*cos(2*pi*n/M));
h_blackman = wc/pi * sinc(wc*n/pi).*(0.42 - 0.5*cos(2*pi*n/M)+0.08*cos(4*pi*n/M));

[H_ret, f_filtro] = freqz(h_ret, 1, 4096, fs);
[H_hanning, f_filtro] = freqz(h_hanning, 1, 4096, fs);
[H_hamming, f_filtro] = freqz(h_hamming, 1, 4096, fs);
[H_blackman, f_filtro] = freqz(h_blackman, 1, 4096, fs);

figure(3)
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
xline(fc, '--r')
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Retangular');

figure(4)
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
xline(fc, '--r')
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Hanning');

figure(5)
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
xline(fc, '--r')
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Hamming');

figure(6)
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
xline(fc, '--r')
grid on;
xlabel('Frequência (Hz)');
ylabel('dB');
title('Resposta em frequência - FIR Blackman');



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





