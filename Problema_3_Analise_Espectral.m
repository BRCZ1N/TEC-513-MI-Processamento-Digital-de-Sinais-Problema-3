pkg load signal

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% ARQUIVOS DE AUDIO
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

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

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% PARAMETROS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

fc = 3300;
ordem = 100;

n_audios = numel(arquivos);

% Pasta para salvar as figuras
pastaGraficos = 'Graficos';

if exist(pastaGraficos, 'dir') ~= 7
    mkdir(pastaGraficos);
endif

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% PROCESSAMENTO DOS AUDIOS
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

for k = 1:n_audios

    % Leitura do audio
    [y, fs] = audioread(arquivos{k});

    printf('\nArquivo: %s\n', arquivos{k});
    printf('Frequencia de amostragem: %d Hz\n', fs);

    ts = 1/fs;
    Ntotal = size(y, 1);
    tempo = (0:Ntotal-1)*ts;

    nomeBase = strrep(arquivos{k}, '.wav', '');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % SINAL NO DOMINIO DO TEMPO
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    fig1 = figure(2*k-1);

    plot(tempo, y);
    xlabel('Tempo (s)');
    ylabel('Amplitude');
    title(['Sinal de audio - ', titulos{k}]);
    grid on;

    print(fig1, fullfile(pastaGraficos, ...
        [nomeBase '_Tempo.png']), '-dpng', '-r300');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % FFT DO SINAL ORIGINAL
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    Y = fft(y);

    f = (0:Ntotal-1)*(fs/Ntotal);

    fig2 = figure(2*k);

    plot(f, abs(Y));
    xlabel('Frequencia (Hz)');
    ylabel('Magnitude');
    title(['Espectro original - ', titulos{k}]);
    grid on;
    xlim([0 fs/2]);

    print(fig2, fullfile(pastaGraficos, ...
        [nomeBase '_FFT.png']), '-dpng', '-r300');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % PROJETO DO FILTRO FIR PASSA-BAIXAS
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    wn_passa_baixa = fc/(fs/2);

    filtro_passa_baixa = fir1(ordem, wn_passa_baixa, 'low');

    % Resposta em frequencia do filtro (plotada manualmente para ter titulo)
    [H, fH] = freqz(filtro_passa_baixa, 1, 4096, fs);

    fig3 = figure(10+k);

    subplot(2,1,1);
    plot(fH, 20*log10(abs(H)));
    xlabel('Frequencia (Hz)');
    ylabel('Magnitude (dB)');
    title(['Resposta do filtro FIR passa-baixas (ordem ', num2str(ordem), ...
           ', fc = ', num2str(fc), ' Hz) - ', titulos{k}]);
    grid on;
    xlim([0 fs/2]);

    subplot(2,1,2);
    plot(fH, unwrap(angle(H)));
    xlabel('Frequencia (Hz)');
    ylabel('Fase (rad)');
    title('Resposta de fase');
    grid on;
    xlim([0 fs/2]);

    print(fig3, fullfile(pastaGraficos, ...
        [nomeBase '_Resposta_Filtro.png']), '-dpng', '-r300');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % FILTRAGEM DO SINAL
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    sinalFiltrado = filter(filtro_passa_baixa, 1, y);

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % FFT DO SINAL FILTRADO
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    Y_filtrado = fft(sinalFiltrado);

    fig4 = figure(7+k);

    plot(f, abs(Y_filtrado));
    xlabel('Frequencia (Hz)');
    ylabel('Magnitude');
    title(['Espectro filtrado - ', titulos{k}]);
    grid on;
    xlim([0 fs/2]);

    print(fig4, fullfile(pastaGraficos, ...
        [nomeBase '_FFT_Filtrado.png']), '-dpng', '-r300');

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % SALVANDO O AUDIO FILTRADO
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    nomeSaida = [nomeBase '_Filtrado.wav'];

    audiowrite(nomeSaida, sinalFiltrado, fs);

    printf('Audio filtrado salvo: %s\n', nomeSaida);

    printf('Graficos salvos na pasta: %s\n', pastaGraficos);

endfor

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% FIM DO PROCESSAMENTO
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
