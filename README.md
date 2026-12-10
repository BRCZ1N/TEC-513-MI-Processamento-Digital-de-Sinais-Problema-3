# Rodar e testar o filtro FIR na DE1-SoC

Seis passos para rodar e testar o filtro FIR na placa. Tudo é feito a partir da **sua pasta** (`~/conversor-modulo-fir`), nunca do `/opt/morphe`, que é a cópia da turma. Troque `DE-SoC [1-2]` e `de1soc-02` pelos nomes da sua placa (passo 2).

## 1. Ligar a placa

Ligue a fonte, o **USB-Blaster** (o mini-USB ao lado do botão de liga/desliga), o **UART** e o **cabo de rede**. Ligue a placa e espere ela terminar de ligar.

## 2. Descobrir os nomes

```bash
bash
cd ~/conversor-modulo-fir
chmod +x morphe-up.sh
jtagconfig                    # o cabo: o que vem depois de "1)", ex. DE-SoC [1-2]
screen /dev/ttyUSB0 115200    # dê Enter; a placa: o que vem antes de "login:", ex. de1soc-02
```

Para sair do `screen`: Ctrl+A, depois K, depois y.

O `jtagconfig` só mostra os cabos USB-Blaster ligados **neste** computador; por isso estes passos são feitos no computador ligado à placa.

## 3. Gravar a placa com a sua versão

```bash
./morphe-up.sh --setup-ssh --board de1soc-02                      # só na 1ª vez neste computador (senha: morphe)
./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soc-02 --deploy
```

Tem que terminar com `ok os quatro testes passaram`. A partir daí, não desligue o USB-Blaster. Com um cabo só no `jtagconfig`, dá para tirar o `--cable '...'`.

## 4. Testar o hardware pela serial

Abra a serial (`screen /dev/ttyUSB0 115200`), entre com `root` e senha `morphe`, e rode `cd ~/morphe`.

Os números estão em Q15.16: o valor real vezes 65536, em hexadecimal (1,5 → `0x00018000`). O `devmem` com um valor no fim **escreve** no endereço e não mostra nada; sem valor, **lê** e mostra o número.

### Teste A: a multiplicação (1,5 × 2,25)

```bash
./devmem 0xFF200180 32 0x00018000   # a = 1,5
./devmem 0xFF200190 32 0x00024000   # b = 2,25
./devmem 0xFF2001A0                 # lê y: tem que dar 0x00036000 (3,375)
```

### Teste B: o filtro com um impulso

Pesos 0,25 0,5 0,25 e entrada 0 0 1 0 0: a saída tem que repetir os pesos.

```bash
./devmem 0xC001C000 32 0x00004000   # h[0] = 0,25
./devmem 0xC001C004 32 0x00008000   # h[1] = 0,5
./devmem 0xC001C008 32 0x00004000   # h[2] = 0,25
./devmem 0xC0010000 32 0            # x = 0 0 1 0 0
./devmem 0xC0010004 32 0
./devmem 0xC0010008 32 0x00010000
./devmem 0xC001000C 32 0
./devmem 0xC0010010 32 0
./devmem 0xFF2001D0 32 5            # 5 amostras
./devmem 0xFF2001E0 32 3            # 3 pesos
./devmem 0xFF2001B0 32 0            # start: 0 e depois 1
./devmem 0xFF2001B0 32 1
./devmem 0xFF2001C0                 # done: 0x00000001
./devmem 0xC0014000                 # y[0]: 0x00004000
./devmem 0xC0014004                 # y[1]: 0x00008000
./devmem 0xC0014008                 # y[2]: 0x00004000
./devmem 0xFF2001B0 32 0            # baixa o start
```

Se os valores baterem, o filtro está rodando na FPGA.

## 5. Rodar o aplicativo com o áudio

```bash
cd ~/conversor-modulo-fir/Python
python3 morphe_app.py
```

1. Em **Placas do laboratório**, confira o **✓ você está aqui** na sua placa (senão, clique em **Usar**).
2. **Filtro FIR (.wav → FPGA)** → **Abrir .wav...** → `SinalRuidoso.wav`.
3. Chaves: **SW2** liga o filtro; **SW1 SW0** = 00 Retangular, 01 Hamming, 10 Hanning, 11 Blackman.
4. fc = 3000, M = 101 → **Filtrar na FPGA**.
5. A barra de baixo chega a `bloco 89 de 89` e termina com **OK**: o áudio inteiro passou pela FPGA e bateu com o Python.
6. **Salvar .wav filtrado...** para ouvir.

## 6. Devolver a placa

```bash
cd ~/conversor-modulo-fir && ./morphe-up.sh --down
cd /opt/morphe && ./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soc-02
```

O segundo comando só **usa** o script da turma para regravar a placa; nada é alterado no `/opt/morphe`.

## Se der errado

| Problema | O que fazer |
| --- | --- |
| `jtagconfig: command not found` | digite `bash` e repita |
| `Permission denied` no `./morphe-up.sh` | `chmod +x morphe-up.sh` |
| `opcao desconhecida: [1-2]` | o nome do cabo vai entre aspas: `'DE-SoC [1-2]'` |
| `nenhuma placa chamada [1-2] respondeu` | o `--board` leva o nome da placa (`de1soc-02`), não o do cabo |
| o `devmem` lê 0, ou a placa trava | grave a placa de novo (passo 3) antes de usar o `devmem` |
| `./devmem: No such file or directory` | `cd ~/morphe && make devmem` |
| aplicativo: `opcode desconhecido` ou `bitstream ... nao e o deste servidor` | passo 3 de novo, com `--deploy`, e confira o ✓ na sua placa |
| barra com **ATENÇÃO** | ponha **Janela da referência** em **Automática (a da placa)** |

## Endereços usados

| Componente | Para o `devmem` | O que é |
| --- | --- | --- |
| `fir_teste_a`, `fir_teste_b`, `fir_teste_y` | `0xFF200180`, `0xFF200190`, `0xFF2001A0` | entradas e saída do teste da multiplicação |
| `fir_start`, `fir_done` | `0xFF2001B0`, `0xFF2001C0` | começa / terminou |
| `fir_nsamples`, `fir_ntaps` | `0xFF2001D0`, `0xFF2001E0` | quantas amostras / quantos pesos |
| `fir_sw` | `0xFF2001F0` | as chaves SW3 a SW0 |
| `fir_x`, `fir_y`, `fir_h` | `0xC0010000`, `0xC0014000`, `0xC001C000` | memórias: entrada, saída, pesos (posição i = base + 4·i) |
