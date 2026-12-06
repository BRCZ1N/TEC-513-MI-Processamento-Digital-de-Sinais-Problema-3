
pkg load signal

arquivos = {
    'SinalRuidoso.wav',
    'SinalRuidoso_Ruido_Inicio.wav',
    'SinalRuidoso_Ruido_Final.wav'
};

titulos = {
    'Sinal Ruidoso Completo',
    'Ruido no Inicio',
    'Ruido no Final'
};


fc = 300;
ordem = 40;
n_audios = length(arquivos);

for k = 1:n_audios

    % Leitura do audio
    [y, fs] = audioread(arquivos{k});

    printf('\nArquivo: %s\n', arquivos{k});
    printf('Frequencia de amostragem: %d Hz\n', fs);

    ts = 1/fs;
    Ntotal = length(y);
    tempo = (0:Ntotal-1)*ts;

    figure(2*k-1);

    plot(tempo, y);
    xlabel('Tempo (s)');
    ylabel('Amplitude');
    title(['Sinal de audio - ', titulos{k}]);
    grid on;

    Y = fft(y);

    f = (0:Ntotal-1)*(fs/Ntotal);

    figure(2*k);

    plot(f, abs(Y));
    xlabel('Frequencia (Hz)');
    ylabel('Magnitude');
    title(['Espectro original - ', titulos{k}]);
    grid on;
    xlim([0 fs/2]);

    wn_passa_baixa = fc/(fs/2);

    filtro_passa_baixa = fir1(ordem, wn_passa_baixa, 'low');

    figure(7);

    freqz(filtro_passa_baixa, 1, 1024, fs);

    sinalFiltrado = filter(filtro_passa_baixa, 1, y);

    Y_filtrado = fft(sinalFiltrado);

    figure(6+k);

    plot(f, abs(Y_filtrado));
    xlabel('Frequencia (Hz)');
    ylabel('Magnitude');

    title(['Espectro filtrado - ', titulos{k}]);

    grid on;
    xlim([0 fs/2]);

    nomeSaida = strrep(arquivos{k}, '.wav', '_Filtrado.wav');

    audiowrite(nomeSaida, sinalFiltrado, fs);

    printf('Audio filtrado salvo: %s\n', nomeSaida);

endfor


