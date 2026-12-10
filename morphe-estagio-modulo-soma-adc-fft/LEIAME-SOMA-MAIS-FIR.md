# Versão da soma com o FIR do Problema 03

Esta pasta é a `morphe-estagio-modulo-soma-adc-fft` (o gabarito do roteiro, com
a soma) com o FIR acrescentado por cima. **A soma continua inteira**, e os dois
módulos convivem: a soma é o opcode 9 e o FIR são os opcodes 10 e 11.

O FIR veio do `conversor-modulo-fir`. Dá para filtrar o .wav de duas formas, nenhuma
delas com pendrive:

- **pelo PC** (opcode 10): o aplicativo lê o arquivo e manda os blocos para a placa;
- **na placa** (opcode 11): o servidor lê `/root/morphe/SinalRuidoso.wav` do cartão
  SD e grava `/root/morphe/saida_filtrada.wav`.

## O que foi acrescentado

| Camada | Arquivo | O que mudou |
|---|---|---|
| FPGA | `Quartus/fir.v`, `fir_core.v`, `q1516_sat.v` | **novos**: o FIR, iguais aos do conversor |
| FPGA | `Quartus/hex7seg.v` | **novo** e opcional: o estado no display (veja o final) |
| FPGA | `Quartus/soc_system.qsys` | ganhou os 11 componentes do FIR (abaixo); os da soma continuam |
| FPGA | `Quartus/ghrd_top.v` | os fios, as portas do `u0`, o `fir_core_teste`, o `fir_inst` e os LEDs do FIR, depois dos da soma |
| FPGA | `Quartus/soc_system.qsf` | a lista de arquivos ganhou `q1516_sat.v`, `fir_core.v` e `fir.v` |
| HPS | `C/morphe_server.c` | `handle_fir` (opcode 10) e `handle_fir_arquivo` (opcode 11), ao lado da `handle_soma` |
| HPS | `C/morphe_protocol.h`, `C/morphe_config.h` | os opcodes, o status de erro de arquivo, os limites e a pasta do .wav na placa |
| PC | `Python/fir_window.py`, `wav_io.py` | **novos**: a janela do FIR, com os dois botões |
| PC | `Python/morphe_protocol.py`, `morphe_config.py`, `morphe_app.py` | os pedidos e respostas do FIR, os limites e o botão no menu |

Os endereços não batem com nada da soma. Esta é a tabela tirada do `.qsys` já
juntado:

| Ponte | Soma | FIR |
|---|---|---|
| larga (h2f), memórias | `soma_a/b/y`: 0x40000, 0x41000, 0x42000 | `fir_x` 0x10000, `fir_y` 0x14000, `fir_h` 0x1C000 |
| leve (lw), PIOs | 0x130 a 0x170 | 0x180 a 0x1F0 (`fir_teste_a/b/y`, `start`, `done`, `nsamples`, `ntaps`, `sw`) |

## O que precisa ser feito na estação (com o Quartus 20.1)

Os arquivos que as ferramentas geram e que vieram nesta versão (`soc_system/`,
`soc_system.sopcinfo`, `C/hps_0.h` e o `.sof`) são **antigos**: nem a soma está
neles. Por isso é preciso gerar e compilar tudo de novo:

1. **Platform Designer.** Abra o `soc_system.qsys`. Confira se aparecem
   **0 Errors** e se o Address Map bate com a tabela acima. Rode o
   **Generate HDL**.
2. **Quartus.** Rode o **Ctrl+K** (pega os erros em 1 minuto) e depois o
   **Ctrl+L** (a compilação completa).
3. **No terminal**, dentro de `Quartus/`:

   ```
   python3 gen_hps_header.py
   grep "SOMA_\|FIR_" ../C/hps_0.h
   ```

   Tem que aparecer tanto o `SOMA_A_BASE` quanto o `FIR_X_BASE`.
4. **Na placa:** `./morphe-up.sh --cable 'CABO' --board PLACA --deploy`

Se o Platform Designer reclamar do `.qsys` juntado, há um plano B: abra o
`soc_system.qsys` original desta versão e acrescente os componentes do FIR à
mão. A tabela acima tem os endereços. As memórias são On-Chip Memory dual-port
de 32 bits: `fir_x` e `fir_y` com 16384 bytes, `fir_h` com 1024 bytes. Os PIOs
são de 32 bits, exceto `fir_start`, `fir_done` (1 bit) e `fir_sw` (4 bits,
Input). O resto do `ghrd_top.v` e do servidor continua valendo.

## Testes

- **Pela serial (Parte A do FIR):**

  ```
  ./devmem 0xFF200180 32 0x00018000
  ./devmem 0xFF200190 32 0x00024000
  ./devmem 0xFF2001A0
  ```

  O último comando tem que dar `0x00036000` (1,5 × 2,25 = 3,375). A soma
  continua em 0xFF200150, 0xFF200160 e 0xFF200170.
- **No aplicativo:** o menu tem a **Soma** e o **Filtro FIR**.
  - No Filtro FIR, há dois caminhos. O primeiro é **"Abrir .wav..." → "Filtrar
    na FPGA"**, pelo PC.
  - O segundo é **"Filtrar o .wav que está na placa"**. Antes de usá-lo, copie o
    arquivo para a placa, uma vez só:

    ```
    scp SinalRuidoso.wav root@IP_DA_PLACA:/root/morphe/
    ```

    A senha é `morphe`.
  - As chaves: **SW2** liga o filtro; **SW1 e SW0** escolhem a janela (00
    retangular, 01 Hamming, 10 Hanning, 11 Blackman).

## O que já foi conferido aqui, sem placa

- O `.qsys` juntado é um XML válido. A parte comum às duas versões (HPS, FFT,
  ADC, pontes) é idêntica nas duas, então o FIR entrou sem mexer nela.
- O mapa de endereços final não tem nenhuma sobreposição.
- O servidor compilou sem avisos, com um `hps_0.h` que tem a soma e o FIR, e
  com os dois módulos ativos.
- O caminho "na placa" foi testado à parte, com um modelo do `fir.v`. A saída
  bateu bit a bit com o caminho pelo PC.
- O Python compila, e o protocolo tem os opcodes 9, 10 e 11.

**Ainda não foram feitos:** o Generate HDL, a compilação no Quartus e o teste
na placa.

## Opcional: estado no display HEX0

O passo a passo é o mesmo do `LEIAME-PROBLEMA03.md` do conversor:
1. Adicione um PIO `fir_status` de 8 bits, Output, em **0x200**.
2. Adicione o `hex7seg.v` ao projeto.
3. Ligue o HEX0 no `ghrd_top.v`.

O servidor percebe o PIO novo sozinho, pelo `hps_0.h`.
