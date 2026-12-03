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
ordem = 40;
wn_passa_baixa = fc / (fs / 2);
filtro_passa_baixa = fir1(ordem, wn_passa_baixa, 'low');
figure(3)
freqz(filtro_passa_baixa, 1, 1024, fs);
sinalRuidosoFiltrado = filter(filtro_passa_baixa, 1, y); % filtro_passa_baixa é o sinal de entrada e y é o sinal filtrado

figure(4)
plot(f,abs(sinalRuidosoFiltrado));
xlabel('Frequência (Hz)');
ylabel('Magnitude');
title(sprintf("Espectro do sinal ruidoso filtrado em frequência de corte: %d Hz",fc));
grid on;
xlim([0 fs/2]);

audiowrite('SinalRuidosoFiltrado.wav',sinalRuidosoFiltrado,fs);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%Testando janelamentos





