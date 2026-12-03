pkg load signal
[y,fs]=audioread('SinalRuidoso.wav');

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
ordem = 20;
wn = fc / (fs / 2);
filtro_passa_baixa = fir1(ordem, wn, 'low');
freqz(filtro_passa_baixa, 1, 1024, fs);
sinalRuidosoFiltrado = filter(filtro_passa_baixa, 1, y); % x é o sinal de entrada e y é o sinal filtrado

audiowrite('SinalRuidosoFiltrado.wav',sinalRuidosoFiltrado,fs);




