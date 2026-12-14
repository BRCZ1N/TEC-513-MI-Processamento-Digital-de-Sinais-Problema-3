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
./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soc-02 --deploy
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

./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soc-02 --deploy   # sobe tudo na placa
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

Nos comandos abaixo, troque `'DE-SoC [1-2]'` e `de1soc-02` pelos seus. O cabo vai **entre aspas simples**. Com uma placa só ligada no computador, dá para tirar o `--cable`.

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
./morphe-up.sh --setup-ssh --board de1soc-02                       # só na 1ª vez neste computador (senha: morphe)
./morphe-up.sh --cable 'DE-SoC [1-2]' --board de1soc-02 --deploy
```

Isso **grava o `.sof`** na FPGA, **envia e compila o servidor em C** na placa e liga o **tether** (mantém a licença da FFT).
