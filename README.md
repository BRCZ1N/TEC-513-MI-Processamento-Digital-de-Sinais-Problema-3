# TEC513 – Problema 3: Filtro FIR na DE1-SoC

Filtro FIR passa-baixas por janelamento (Retangular, Hamming, Hanning, Blackman) calculado na **FPGA** da DE1-SoC, dentro da plataforma **Morphe**:

```
PC (app Python)  ──rede──>  HPS da placa (servidor em C)  ──pontes──>  FPGA (fir.v)
```

- O **Python** abre o `.wav`, manda o áudio em blocos, recebe a saída filtrada, compara com o NumPy e salva o resultado.
- O **servidor em C** lê as chaves, calcula os coeficientes da janela e manda tudo para a FPGA.
- A **FPGA** faz a convolução `y[n] = Σ h[k]·x[n−k]` em ponto fixo Q15.16.

## O que tem neste repositório

| Pasta / arquivo | O que é |
| --- | --- |
| `Problema_3_Filtro.m` | script do Octave: projeto das 4 janelas, filtragem e análise dos trechos (gera 27 figuras em `Graficos/`) |
| `Problema_3_Analise_Espectral.m` | análise espectral do sinal |
| `SinalRuidoso*.wav`, `Filtrado_*.wav` | áudio de entrada e saídas do Octave |
| `Graficos/` | gráficos gerados no Octave |
| `morphe-estagio-modulo-soma-adc-fft/` | o projeto da placa (Quartus + C + Python) |
| `.../Quartus/fir.v`, `fir_core.v`, `q1516_sat.v` | o filtro FIR em Verilog |
| `.../Quartus/ghrd_top.v`, `soc_system.qsys` | ligação do FIR às chaves, LEDs e ao HPS |
| `.../C/morphe_server.c` | servidor da placa (comando do FIR e cálculo dos coeficientes) |
| `.../Python/fir_window.py` | janela "Filtro FIR" do aplicativo |

---

## Dia do lab: o projeto já foi compilado antes

Se o Verilog e o Qsys **não mudaram**, não precisa gerar HDL nem compilar no Quartus de novo. O `.sof` e o `hps_0.h` continuam valendo.

```bash
cd ~/Downloads/TEC-513-MI-Processamento-Digital-de-Sinais-Problema-3/morphe-estagio-modulo-soma-adc-fft

ls Quartus/output_files/*.sof        # o .sof tem que aparecer
grep -c FIR_X_BASE C/hps_0.h         # tem que dar 1

jtagconfig                           # descobre o cabo
./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soclinux --deploy
cd Python && python3 morphe_app.py   # abre o app → "Filtro FIR"
```

Use o `--deploy` mesmo sem ter mudado nada: outro grupo pode ter deixado o servidor **dele** na placa, e o `--deploy` põe o de vocês de volta. O `.sof` é gravado na FPGA toda vez (ela perde a configuração quando desliga).

Só refaça o passo 3 (Quartus) se o `.sof` sumiu, se o `grep` deu 0 ou se aparecer "este servidor foi compilado sem o FIR".

---

## Resumo rápido (quem já fez uma vez)

```bash
cd ~/Downloads/TEC-513-MI-Processamento-Digital-de-Sinais-Problema-3/morphe-estagio-modulo-soma-adc-fft

# só se mudou Verilog/Qsys: Platform Designer → Generate HDL, Quartus → Ctrl+L, depois:
cd Quartus && python3 gen_hps_header.py && grep -c FIR_X_BASE ../C/hps_0.h && cd ..   # tem que dar 1

./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soclinux --deploy   # sobe tudo na placa
cd Python && python3 morphe_app.py                                   # abre o app → "Filtro FIR"
cd .. && ./morphe-up.sh --down --stop-server                         # no fim
```

---

## Passo a passo completo

> Trabalhe sempre na **sua cópia** do projeto (ex.: `/home/alunopds/Downloads/...`), **nunca** no `/opt/morphe` (é a cópia da turma).
> Nos computadores do lab a conta é `alunopds`, compartilhada: use uma pasta com o nome do grupo e salve os resultados no pendrive/GitHub antes de sair.
> Não use `sudo` no `morphe-up.sh` e não grave a placa pelo Programmer do Quartus (quem grava é o `morphe-up.sh`).

### 0. Pegar o projeto

Baixe o zip do GitHub e descompacte (pode ser em `Downloads`) **ou** faça `git clone`. Evite espaços e acentos no nome das pastas.

```bash
cd ~/Downloads/TEC-513-MI-Processamento-Digital-de-Sinais-Problema-3/morphe-estagio-modulo-soma-adc-fft
chmod +x morphe-up.sh
```

(O nome da primeira pasta pode terminar em `-master` se veio do zip.)

### 1. Ligar a placa

Fonte, **USB-Blaster** (mini-USB ao lado do botão liga/desliga), **UART** (serial) e **cabo de rede**. Ligue e espere uns 30–60 s.

### 2. Descobrir o cabo e a placa

```bash
bash
jtagconfig        # o cabo: o que vem depois de "1)", ex.: DE-SoC [1-2]
```

A placa pode ser indicada pelo **nome** (melhor, o IP muda) ou pelo **IP**:

| Placa | Nome | IP (pode mudar) |
| --- | --- | --- |
| placa 1 | `de1soclinux` | 172.16.230.24 |
| placa 2 | `de1soc-02` | 172.16.230.52 |

Para confirmar o nome pela serial: `screen /dev/ttyUSB0 115200` (ou `ttyUSB1`), dê Enter; o nome aparece antes de `login:`. Sair do `screen`: **Ctrl+A**, **K**, **y**.

Os comandos estão com a placa **`de1soclinux`** (placa 1). Se usar outra, troque o `--board`; confira também o cabo `'DE-SoC [1-2]'` com o `jtagconfig`. O cabo vai **entre aspas simples**. Com uma placa só ligada no computador, dá para tirar o `--cable`.

### 3. Gerar o hardware (Quartus) — só se mudou Verilog ou Qsys

Precisa ser feito se o `hps_0.h` não tiver o FIR. Confira antes:

```bash
grep -c FIR_X_BASE C/hps_0.h     # 1 = já está ok, pule para o passo 4; 0 = faça este passo
```

**3.1 Abrir**
1. Quartus 20.1 → **File → Open Project** → `Quartus/soc_system.qpf`.
2. **Tools → Platform Designer** → abrir `soc_system.qsys`.

**3.2 Conferir no Platform Designer (antes do Generate)**
- Mensagens: **0 Errors** (warnings tudo bem).
- Componentes do FIR presentes: memórias `fir_x`, `fir_y`, `fir_h`; PIOs `fir_teste_a/b/y`, `fir_start`, `fir_done`, `fir_nsamples`, `fir_ntaps`, `fir_sw`.
- Clock e reset ligados; memórias na ponte **h2f**, PIOs na ponte **lw**.
- **Address Map** igual à tabela [Endereços](#endereços-usados).
- **Não** clique em *Assign Base Addresses* (muda os endereços e quebra o C).
- **Ctrl+S** para salvar.

**3.3 Gerar e compilar**
1. **Generate → Generate HDL** (Verilog, simulação "None") → espere 0 errors.
2. No Quartus: **Ctrl+K** (análise rápida) e depois **Ctrl+L** (compilação completa, gera o `.sof`).

**3.4 Gerar o `hps_0.h`**

```bash
cd Quartus
python3 gen_hps_header.py          # deve mostrar algo como "37 dispositivos em 2 master"
grep -c FIR_X_BASE ../C/hps_0.h    # tem que dar 1
cd ..
```

### 4. Subir na placa

```bash
./morphe-up.sh --setup-ssh --board de1soclinux                       # só na 1ª vez neste computador (senha: morphe)
./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soclinux --deploy
```

Isso **grava o `.sof`** na FPGA, **envia e compila o servidor em C** na placa e liga o **tether** (mantém a licença da FFT). Tem que terminar com os testes passando (`ok`).

Quando usar cada forma:

| Situação | Comando |
| --- | --- |
| mudou o C ou gerou `hps_0.h` novo | `./morphe-up.sh --cable '...' --board ... --deploy` |
| só reconectar (depois de um `--down`, ou placa religada) | `./morphe-up.sh --cable '...' --board ...` |
| mudou só o Python | nada, só abrir o app de novo |
| ver o que está no ar | `./morphe-up.sh --status` |

### 5. Testar o hardware pela serial (opcional, mas bom para a apresentação)

Entre na placa pela serial (`screen /dev/ttyUSB0 115200`) ou pela rede (`ssh root@<IP>`), usuário `root`, senha `morphe`, e rode `cd ~/morphe`.

Os números estão em **Q15.16**: valor real × 65536, em hexadecimal (1,5 → `0x00018000`). O `devmem` com um valor no fim **escreve**; sem valor, **lê**.

**Teste A — multiplicação (1,5 × 2,25 = 3,375)**

```bash
./devmem 0xFF200180 32 0x00018000   # a = 1,5
./devmem 0xFF200190 32 0x00024000   # b = 2,25
./devmem 0xFF2001A0                 # tem que dar 0x00036000
```

**Teste B — o filtro com um impulso** (pesos 0,25 0,5 0,25; entrada 0 0 1 0 0; a saída repete os pesos)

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

### 6. Rodar o aplicativo

```bash
cd Python
python3 morphe_app.py
```

1. Em **Placas do laboratório**, confira o **✓ você está aqui** na sua placa (senão, **Usar**).
2. Abra **Filtro FIR (.wav → FPGA)** → **Abrir .wav...** → `SinalRuidoso.wav`.
3. Coloque **fc = 3300** e **M = 101** (os mesmos do Octave). M par vira ímpar sozinho (100 → 101).
4. Ajuste as **chaves** (ver tabela abaixo). Deixe **Janela da referência** em **Automática**.
5. **Filtrar na FPGA**. A barra de baixo vai até `bloco 89 de 89` e termina com **OK**: o áudio inteiro passou pela FPGA e bateu com o NumPy.
6. **Salvar .wav filtrado...** — salva direto na pasta `Python/`, sem perguntar:
   - `saida_FPGA_<janela>_fc<fc>_M<M>.wav` (ex.: `saida_FPGA_Hamming_fc3300_M101.wav`)
   - `saida_FPGA_<janela>_fc<fc>_M<M>.png` (os 3 gráficos da tela)
   - com SW2 desligada: `saida_FPGA_Desligado.wav/.png`
   - salvar de novo com a mesma janela, fc e M **substitui** o arquivo anterior.
7. Repita para as 4 janelas.

Os gráficos são em escala **linear**: |H(f)| vai de 0 a 1 (1 = passa, 0 = corta, linha tracejada = fc) e o espectro é normalizado pelo pico da entrada.

Para achar os arquivos: `ls saida_FPGA_*` na pasta `Python`, ou veja o caminho na barra de status.

### 7. Desligar

```bash
cd ..                                  # raiz do projeto
./morphe-up.sh --down --stop-server    # encerra o tether e para o servidor da placa
```

Feche o app antes. Para reconectar depois, é só o passo 4: `./morphe-up.sh --cable '...' --board ...` (com `--deploy` se outro grupo usou a placa no meio).

Para devolver a placa com a versão da turma (opcional):

```bash
cd /opt/morphe && ./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soclinux
```

(Só **usa** o script da turma; nada é alterado no `/opt/morphe`.)

---

## Chaves e LEDs

As chaves podem ser mudadas com a placa ligada, sem desligar nada. A janela vem **só das chaves**, lidas a cada filtragem.

| Chave | Função |
| --- | --- |
| **SW2** | 1 = filtro ligado; 0 = saída igual à entrada |
| **SW1 SW0** | 00 Retangular · 01 Hamming · 10 Hanning · 11 Blackman (SW1 é o bit mais significativo) |

| LED | Significado |
| --- | --- |
| LEDR9, LEDR8, LEDR7 | espelham SW2, SW1, SW0 (ex.: Hamming ligado = LEDR9 e LEDR7 acesos) |
| LEDR4 | ocupado (calculando) |
| LEDR5 | terminou |
| LEDR6 | erro |

## Como funciona na FPGA

| Parte | Onde roda | O que faz |
| --- | --- | --- |
| App em Python | PC | abre o `.wav`, divide em blocos, manda pela rede, recebe a saída, compara com o NumPy e mostra os gráficos |
| Servidor em C | HPS (ARM da placa) | lê as chaves, **calcula os coeficientes** (mesmas fórmulas do Octave, normalizados para soma 1), converte para Q15.16 e conversa com a FPGA |
| `fir.v` | FPGA | faz só a convolução `y[n] = Σ h[k]·x[n−k]` |

**Ponto fixo Q15.16.** Valor real × 65 536, guardado como inteiro de 32 bits (1 bit de sinal, 15 inteiros, 16 de fração). Produto 32 × 32 → 64 bits, acumulador de 64 bits. No fim: soma 2¹⁵, desloca 16 bits (arredonda) e satura.

**Um único MAC e uma máquina de estados.** O MAC é o multiplicador do `fir_core.v` (x·h, 64 bits) mais o acumulador `acc` do `fir.v` (`acc <= acc + prod_r`, no estado S_ACC); a máquina de estados não faz conta, só comanda. Para cada saída `y[j]`, o contador `k` percorre os 101 coeficientes, com 4 estados por coeficiente (endereço → espera a memória → multiplica → acumula); depois 2 estados gravam `y[j]`. São **4M + 2 = 406 ciclos por saída**: cerca de 32 ms por bloco e cerca de 3 s para os 8 s de áudio, a 50 MHz.

**Blocos.** O sinal tem 352 800 amostras, mas a memória `fir_x` cabe 4 096. O áudio vai em **89 blocos**; cada bloco repete as 100 últimas amostras do anterior (sem emendas) e gera 3 996 saídas novas. O app põe 50 zeros em cada ponta para compensar o atraso de 50 amostras.

**Ida e volta de cada bloco.**
1. O app manda o bloco pela rede.
2. O HPS escreve `h` em `fir_h`, o bloco em `fir_x` e sobe o **start**.
3. A FPGA calcula, grava em `fir_y` e sobe o **done**.
4. O HPS lê `fir_y`, baixa o start e devolve as saídas ao app.
5. O app manda o próximo bloco, até o 89º.

A FPGA não envia nada sozinha: só grava na memória e levanta o done. Quem busca é o HPS.

**Validação.** A cada filtragem o app calcula a mesma convolução em ponto flutuante e compara amostra por amostra, com tolerância de arredondamento de Q15.16 (`(0,5·M·max(1, pico) + 0,5)/65536`). Se bater, a barra mostra **OK**.

## Comparar com o Octave

O `Problema_3_Filtro.m` usa os mesmos parâmetros da placa:

- `fc = 3300`, **ordem M = 100** → **101 coeficientes** (na interface do app aparece M = 101, o número de coeficientes; é o mesmo filtro). Ordem par: centro em n = 50, atraso inteiro de 50 amostras e fase linear.
- A sinc é deslocada com `k = n - M/2` e multiplicada pela janela em `n = 0:M` (mesmas fórmulas do servidor).
- A filtragem usa `conv(h, x)` e corta `M/2` amostras do início para compensar o atraso.
- Diferença pequena: o servidor **normaliza** os coeficientes (`h = h / sum(h)`, ganho 1 na passagem) e o script não. Para bater exatamente, acrescente essa linha.
- A entrada tem picos de até 185 nas primeiras e últimas amostras (artefato do arquivo). Ao salvar em `.wav`, valores acima de 1 são cortados; para comparar, use os valores em ponto flutuante.

**Figuras do script** (pasta `Graficos/`, uma imagem por figura):

| Figuras | Conteúdo |
| --- | --- |
| 1 | sinal ruidoso no tempo |
| 2 a 13 | para cada janela: resposta ao impulso, magnitude linear e magnitude em dB |
| 14 a 17 | espectro filtrado de cada janela |
| 18 | resposta em dB do filtro do `fir1` |
| 19 a 27 | sinal completo, ruído do início e ruído do final: tempo, FFT e FFT filtrada |

**Resultado das janelas** (M = 100, fc = 3,3 kHz):

| Janela | Atenuação na rejeição | Largura da transição | Ruído acima de 3,75 kHz |
| --- | --- | --- | --- |
| Retangular | −21 dB | ≈ 390 Hz | −39,9 dB |
| Hanning | −44 dB | ≈ 1,35 kHz | −48,1 dB |
| **Hamming** | **−53 dB** | **≈ 1,44 kHz** | **−49,7 dB** |
| Blackman | −74 dB | ≈ 2,4 kHz | −42,3 dB |

A Hamming teve o melhor equilíbrio. A Blackman atenua mais longe do corte, mas a transição larga deixa passar o ruído que começa em 3,75 kHz, a só 450 Hz do corte.

## Se der errado

| Problema | O que fazer |
| --- | --- |
| `jtagconfig: command not found` | digite `bash` e repita |
| `Permission denied` no `./morphe-up.sh` | `chmod +x morphe-up.sh` |
| `opcao desconhecida: [1-2]` | o cabo vai entre aspas: `'DE-SoC [1-2]'` |
| `nenhuma placa chamada [1-2] respondeu` | o `--board` leva o nome da placa (`de1soclinux`), não o do cabo |
| "este servidor foi compilado sem o FIR" | `grep -c FIR_X_BASE C/hps_0.h` dá 0 → faça o passo 3 inteiro e depois o 4 com `--deploy` |
| "o tether ... pertence a conta ..." | outra pessoa subiu a placa; ela precisa rodar `./morphe-up.sh --down` |
| `screen` termina na hora (`[screen is terminating]`) | faltou o número: `/dev/ttyUSB0` ou `/dev/ttyUSB1` |
| `screen` abre mas Enter não mostra nada | tente o outro `ttyUSB`, ou use a rede: `ssh root@<IP>` |
| `devmem` lê 0 ou a placa trava | grave a placa de novo (passo 4) antes do `devmem` |
| `./devmem: No such file or directory` | `cd ~/morphe && make devmem` |
| app: `opcode desconhecido` / `bitstream ... nao e o deste servidor` | passo 4 com `--deploy` e confira o ✓ na sua placa |
| barra com **ATENÇÃO** | ponha **Janela da referência** em **Automática** |
| não acha o `.wav` salvo | está em `Python/` do projeto; `ls saida_FPGA_*` ou `find ~ -name "saida_FPGA_*"` |
| `python3 fir_window.py` não abre nada | esse arquivo é só a janela do filtro; abra o app com `python3 morphe_app.py` |
| a pasta do projeto sumiu da conta `alunopds` | a conta é compartilhada: baixe de novo do GitHub e confira o `.sof` e o `hps_0.h` |

## Endereços usados

| Componente | Endereço (`devmem`) | O que é |
| --- | --- | --- |
| `fir_teste_a`, `fir_teste_b`, `fir_teste_y` | `0xFF200180`, `0xFF200190`, `0xFF2001A0` | teste da multiplicação |
| `fir_start`, `fir_done` | `0xFF2001B0`, `0xFF2001C0` | começa / terminou |
| `fir_nsamples`, `fir_ntaps` | `0xFF2001D0`, `0xFF2001E0` | quantas amostras / quantos pesos |
| `fir_sw` | `0xFF2001F0` | chaves SW3 a SW0 |
| `fir_x`, `fir_y`, `fir_h` | `0xC0010000`, `0xC0014000`, `0xC001C000` | memórias: entrada, saída, pesos (posição i = base + 4·i) |
| soma (não mexer) | `0xC0040000`–`0xC0042000`, `0xFF200130`–`0xFF200170` | módulo da soma, que continua no projeto |

Ponte leve (lw, PIOs) começa em `0xFF200000`; ponte larga (h2f, memórias) em `0xC0000000`.
