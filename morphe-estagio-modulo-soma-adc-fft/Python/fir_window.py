from __future__ import annotations
import os
import threading
import tkinter as tk
from tkinter import ttk, messagebox, filedialog
from typing import Optional
import numpy as np
import matplotlib
matplotlib.use('TkAgg')
from matplotlib.figure import Figure
from matplotlib.backends.backend_tkagg import FigureCanvasTkAgg
import morphe_theme as theme
from morphe_config import FIR_N_MAX, FIR_M_MAX
from morphe_protocol import (build_fir_request, decode_fir_response,
build_fft_request, decode_fft_response)
from plot_toolbar import PlotToolbar
from wav_io import ler_wav, salvar_wav


ESCALA = 1 << 16 # Q15.16
Q_MIN, Q_MAX = -(1 << 31), (1 << 31) - 1
JANELAS = ['Retangular', 'Hamming', 'Hanning', 'Blackman'] # = SW[1:0]
AUTO = 'Automática (a da placa)'
N_FFT = 1024 # a FFT da placa é de 1024 pontos
N_QUADROS = 8 # quadros de 1024 amostras no espectro médio

def para_q1516(x):
    q = np.round(np.asarray(x, dtype=np.float64) * ESCALA)
    return np.clip(q, Q_MIN, Q_MAX).astype(np.int64)

def de_q1516(q):
    return np.asarray(q, dtype=np.float64) / ESCALA

def projeta_fir(tipo, M, wc):
    # o mesmo projeto do servidor (fir_gera_coef), em ponto flutuante
    n = np.arange(M)
    t = n - (M - 1) / 2.0
    hd = np.where(t == 0, wc / np.pi,
    np.sin(wc * t) / (np.pi * np.where(t == 0, 1.0, t)))
    a = 2.0 * np.pi * n / (M - 1)
    w = [np.ones(M), 0.54 - 0.46 * np.cos(a), 0.50 - 0.50 * np.cos(a), 0.42 - 0.50 * np.cos(a) + 0.08 * np.cos(2.0 * a)][tipo]
    h = hd * w

    return h / h.sum()

class FirWindow(tk.Toplevel):
    def __init__(self, master):
        super().__init__(master)
        self.title('Morphe -- Filtro FIR por janelamento (FPGA)')
        self.geometry('1280x860')
        self.configure(bg=theme.COLORS['bg'])
        theme.setup_styles(self)

        self.fs = 44100
        self.x: Optional[np.ndarray] = None # entrada (ponto flutuante)
        self.y: Optional[np.ndarray] = None # saída da FPGA (ponto flutuante)
        self.h: Optional[np.ndarray] = None # coeficientes da referência
        self.fc_usada = None
        self.fc_pedida = None
        self.nome_saida = 'saida_filtrada'  # nome do arquivo salvo (muda a cada filtragem)
        self.espec = None # (f, magnitude entrada, magnitude saída, fonte), escala linear

        self.var_fc = tk.IntVar(value=3000)
        self.var_M = tk.IntVar(value=101)
        self.var_ref = tk.StringVar(value=AUTO)
        self.var_arq = tk.StringVar(value='Nenhum arquivo aberto.')
        self.status = tk.StringVar(value='Abra um .wav, escolha fc e M e clique em Filtrar na FPGA.')
        theme.make_status_bar(self, self.status).pack(side='bottom', fill='x')

        root = ttk.Frame(self, style='Main.TFrame', padding=12)
        root.pack(fill='both', expand=True)
        lado = ttk.Frame(root, style='Main.TFrame')
        lado.pack(side='left', fill='y', padx=(0, 12))
        self._build_sidebar(lado)
        area = ttk.Frame(root, style='Main.TFrame')
        area.pack(side='right', fill='both', expand=True)
        self._build_plots(area)
        self._redraw()

    def _build_sidebar(self, parent):
        arq = ttk.LabelFrame(parent, text=' Áudio ', style='Card.TLabelframe', padding=(14, 12, 14, 14))
        arq.pack(fill='x')
        ttk.Button(arq, text='Abrir .wav...', command=self._on_abrir).pack(fill='x')
        ttk.Label(arq, textvariable=self.var_arq, style='SectionHint.TLabel', wraplength=300, justify='left').pack(anchor='w', pady=(8,0))
        flt = ttk.LabelFrame(parent, text=' Filtro passa-baixas ', style='Card.TLabelframe', padding=(14, 12, 14, 14))
        flt.pack(fill='x', pady=(12, 0))
        ttk.Label(flt, text='Frequência de corte fc (Hz)').pack(anchor='w')
        ttk.Spinbox(flt, from_=50, to=22000, increment=50, textvariable=self.var_fc, width=10).pack(anchor='w', pady=(2, 8))
        ttk.Label(flt, text=f'Coeficientes M (ímpar, 3 a {FIR_M_MAX})').pack(anchor='w')
        ttk.Spinbox(flt, from_=3, to=FIR_M_MAX, increment=2, textvariable=self.var_M, width=10).pack(anchor='w', pady=(2, 8))
        ttk.Label(flt, text='Janela da referência (NumPy)').pack(anchor='w')
        ttk.Combobox(flt, textvariable=self.var_ref, state='readonly', width=24, values=[AUTO] + JANELAS).pack(anchor='w', pady=(2, 8))
        ttk.Label(flt, style='SectionHint.TLabel', wraplength=300, justify='left', text='A janela e o liga/desliga vêm das chaves da placa: SW1 SW0 = 00 retangular, 01 Hamming, 10 Hanning, 11 Blackman; SW2 = filtro ligado.').pack(anchor='w', pady=(0, 8))
        
        self.btn = ttk.Button(flt, text='Filtrar na FPGA', style='Primary.TButton', command=self._on_filtrar)
        self.btn.pack(fill='x')
        self.btn_salvar = ttk.Button(flt, text='Salvar .wav filtrado...', command=self._on_salvar, state='disabled')
        self.btn_salvar.pack(fill='x', pady=(8, 0))

    def _build_plots(self, parent):
        self.fig = Figure(figsize=(7, 8), dpi=100)
        self.fig.patch.set_facecolor(theme.COLORS['bg'])
        self.ax_t = self.fig.add_subplot(311)
        self.ax_h = self.fig.add_subplot(312)
        self.ax_s = self.fig.add_subplot(313)
        self.canvas = FigureCanvasTkAgg(self.fig, master=parent)
        self.canvas.get_tk_widget().pack(fill='both', expand=True)
        self.toolbar = PlotToolbar(self.canvas)

    def _redraw(self):
        for ax in (self.ax_t, self.ax_h, self.ax_s):
            ax.clear()
            ax.grid(True, alpha=0.3)
        
        if self.x is not None:
            passo = max(1, self.x.size // 20000)
            t = np.arange(self.x.size)[::passo] / self.fs
            self.ax_t.plot(t, self.x[::passo], lw=0.6, label='entrada')
            if self.y is not None:
                self.ax_t.plot(t, self.y[::passo], lw=0.6, label='saída (FPGA)')
            
            self.ax_t.legend(loc='upper right')
        
        self.ax_t.set(title='Forma de onda', xlabel='tempo (s)', ylabel='amplitude')
        
        if self.h is not None:
            H = np.fft.rfft(self.h, 8192)
            f = np.arange(H.size) * self.fs / 8192
            self.ax_h.plot(f, np.abs(H))  # escala linear: 1 = passa tudo, 0 = corta tudo
            self.ax_h.axvline(self.fc_usada, color='gray', ls='--', lw=0.8)
            self.ax_h.set_ylim(-0.05, 1.15)
        
        self.ax_h.set(title='Resposta do filtro |H(f)| (coeficientes de referência)', xlabel='frequência (Hz)', ylabel='|H(f)|')
        if self.espec is not None:
            f, s_in, s_out, fonte = self.espec
            self.ax_s.plot(f, s_in, lw=0.8, label='entrada')
            self.ax_s.plot(f, s_out, lw=0.8, label='saída filtrada')
            self.ax_s.set_ylim(-0.05, 1.1)
            self.ax_s.legend(loc='upper right')
            self.ax_s.set_title(f'Espectro médio |X(f)| (FFT de 1024 pontos: {fonte})')
        else:
            self.ax_s.set_title('Espectro médio |X(f)|')
        
        self.ax_s.set(xlabel='frequência (Hz)', ylabel='magnitude (1 = pico da entrada)')
        self.fig.tight_layout()
        self.canvas.draw_idle()

    def _on_abrir(self):
        caminho = filedialog.askopenfilename(title='Abrir áudio', filetypes=[('WAV', '*.wav'), ('Todos', '*.*')])
        
        if not caminho:
            return
        try:
            fs, x = ler_wav(caminho)
        except Exception as e:
            messagebox.showerror('Erro ao abrir', str(e))
            return

        self.fs, self.x, self.y, self.h, self.espec = fs, x, None, None, None
        self.btn_salvar.config(state='disabled')
        self.var_arq.set(f'{os.path.basename(caminho)}\n{fs} Hz, {x.size} amostras, ' f'{x.size / fs:.2f} s, pico {np.max(np.abs(x)):.3f}')
        self.status.set('Áudio carregado. Escolha fc e M e clique em Filtrar na FPGA.')
        self._redraw()
    
    def _on_filtrar(self):
        if self.x is None:
            messagebox.showwarning('Atenção', 'Abra um .wav antes.')
            return

        try:
            fc = int(self.var_fc.get())
            M = int(self.var_M.get())

        except (tk.TclError, ValueError):
            messagebox.showerror(
                'Parâmetros',
                'fc e M precisam ser números inteiros.'
            )
            return

        if M % 2 == 0:
            M += 1
            self.var_M.set(M)

        self.fc_pedida = fc  # guarda o fc digitado, para o nome do arquivo salvo

        if not (3 <= M <= FIR_M_MAX) or self.x.size < M:
            messagebox.showerror(
                'Parâmetros',
                f'M ímpar de 3 a {FIR_M_MAX}, e M <= nº de amostras.'
            )
            return

        if not (0 < fc < self.fs / 2):
            messagebox.showerror(
                'Parâmetros',
                f'fc deve estar entre 0 e {self.fs / 2:.0f} Hz.'
            )
            return

        try:
            client = self.master.tcp_panel.make_client()

        except Exception as e:
            messagebox.showerror('Configuração', str(e))
            return

        # Frequência de corte em Q0.16
        wc_q16 = min(
            65535,
            int(round(2.0 * fc / self.fs * 65536))
        )

        # Conversão para Q15.16
        x_q = para_q1516(self.x)

        N = x_q.size
        D = (M - 1) // 2

        # Padding para compensar o atraso do FIR
        xz = np.concatenate([
            np.zeros(D, dtype=np.int64),
            x_q,
            np.zeros(D, dtype=np.int64)
        ])

        # Quantidade máxima de saídas por bloco
        L = FIR_N_MAX - (M - 1)

        if L <= 0:
            messagebox.showerror(
                'Erro',
                'FIR_N_MAX é insuficiente para esse número de coeficientes.'
            )
            return

        n_blocos = (N + L - 1) // L

        self.btn.config(state='disabled')
        self.btn_salvar.config(state='disabled')

        self.status.set(
            f'Enviando {n_blocos} bloco(s) à FPGA...'
        )

    
        def worker():
            try:
                partes = []
                info = None

                for b, ini in enumerate(range(0, N, L)):

                    comp = min(L, N - ini)

                    bloco = xz[
                        ini:ini + comp + M - 1
                    ]

                    # Monta e envia a requisição FIR
                    request = build_fir_request(
                        bloco,
                        M,
                        wc_q16
                    )

                    resp = client.request(request)

                    # Decodifica resposta
                    y_b, inf = decode_fir_response(resp)

                    if y_b.size != comp:
                        raise RuntimeError(
                            f'Bloco {b}: esperava {comp} amostras, '
                            f'vieram {y_b.size}'
                        )

                    if info is not None and inf != info:
                        raise RuntimeError(
                            'As chaves da placa mudaram durante '
                            'o processamento. Refaça a operação.'
                        )

                    info = inf
                    partes.append(y_b)

                    self.after(
                        0,
                        lambda b=b: self.status.set(
                            f'FPGA: bloco {b + 1} de {n_blocos}...'
                        )
                    )

                # Junta todos os blocos
                y_q = np.concatenate(partes)

                self.after(
                    0,
                    lambda: self.status.set(
                        'Calculando o espectro FFT...'
                    )
                )

                # Espectro da entrada e da saída
                p_in, ok1 = self._espectro(
                    client,
                    de_q1516(x_q)
                )

                p_out, ok2 = self._espectro(
                    client,
                    de_q1516(y_q)
                )

                self.after(
                    0,
                    lambda: self._on_resultado(
                        x_q,
                        y_q,
                        M,
                        wc_q16,
                        info,
                        p_in,
                        p_out,
                        ok1 and ok2
                    )
                )

            except Exception as e:
                self.after(
                    0,
                    lambda err=e: self._on_erro(err)
                )

        # Inicia a thread de processamento
        threading.Thread(
            target=worker,
            daemon=True
        ).start()

   

    # FFT de 1024 pontos na FPGA; se falhar, cai para o NumPy (e a barra de status avisa)
    def _fft_fpga(self, client, quadro):
        try:
            # build_fft_request retorna (request, escala)
            request, escala = build_fft_request(quadro)

            # Envia somente os bytes
            resp = client.request(request)

            # Desfaz a escala utilizada na codificação
            X = decode_fft_response(resp, escala)

            if X.size < N_FFT:
                raise ValueError('FFT curta')

            return X, True

        except Exception:
            return np.fft.fft(quadro), False


    def _espectro(self, client, x):
        if x.size < N_FFT:
            x = np.concatenate([x, np.zeros(N_FFT - x.size)])
        inis = np.linspace(0, x.size - N_FFT, N_QUADROS).astype(int)
        w = np.hanning(N_FFT)
        pot, fpga = np.zeros(N_FFT // 2 + 1), True
        
        for i in inis:
            X, ok = self._fft_fpga(client, x[i:i + N_FFT] * w)
            fpga = fpga and ok
            pot += np.abs(X[:N_FFT // 2 + 1]) ** 2
        
        return pot / len(inis), fpga

    def _on_resultado(self, x_q, y_q, M, wc_q16, info, p_in, p_out, fpga_ok):
        xin, y = de_q1516(x_q), de_q1516(y_q)
        wc = np.pi * wc_q16 / 65536.0
        jan = info['janela']
        
        if self.var_ref.get() in JANELAS:
            jan = JANELAS.index(self.var_ref.get())
        
        if jan is None:
            jan = 0
        
        h = projeta_fir(jan, M, wc)
        # referência em ponto flutuante: a mesma entrada (já quantizada) e h exato.
        # 'same' dá y[j] = soma h[k] x[j+D-k]: o atraso de grupo já está compensado.
        ref = np.convolve(xin, h, mode='same') if info['ligado'] else xin
        err = y - ref
        emax = float(np.max(np.abs(err)))
        xmax = max(1.0, float(np.max(np.abs(xin))))
        tol = (0.5 * M * xmax + 0.5) / ESCALA # h arredondado em Q15.16 + arredondamento final
        pe = float(np.sum(err ** 2))
        snr = 10 * np.log10(float(np.sum(ref ** 2)) / pe) if pe > 0 else float('inf')
        fonte = 'FPGA' if fpga_ok else 'NumPy (fallback)'
        # magnitude linear (raiz da potência), normalizada pelo pico da entrada
        ref_mag = max(float(np.sqrt(np.max(p_in))), 1e-20)
        f = np.arange(N_FFT // 2 + 1) * self.fs / N_FFT
        
        self.espec = (f, np.sqrt(p_in) / ref_mag, np.sqrt(p_out) / ref_mag, fonte)
    
        self.y, self.h, self.fc_usada = y, h, wc * self.fs / (2 * np.pi)
        self._redraw()
        self.btn.config(state='normal')
        self.btn_salvar.config(state='normal')
        
        nome = JANELAS[info['janela']] if info['janela'] is not None else '?'

        # nome do arquivo salvo: janela + fc + M (ex.: saida_Hamming_fc3300_M101)
        fc_nome = self.fc_pedida if self.fc_pedida is not None else int(round(self.fc_usada))
        if info['ligado']:
            self.nome_saida = f'saida_FPGA_{nome}_fc{fc_nome}_M{M}'
        else:
            self.nome_saida = 'saida_FPGA_Desligado'
        
        estado = f'janela {nome}' if info['ligado'] else 'filtro DESLIGADO (SW2 = 0), saída = entrada'
        self.status.set(('OK' if emax <= tol else 'ATENÇÃO') + f': {estado}; erro máx. {emax:.2e} (limite {tol:.2e}), ' f'SNR {snr:.1f} dB; FFT: {fonte}')

    def _on_erro(self, err: Exception):
        self.btn.config(state='normal')
        self.status.set('Erro -- ver mensagem.')
        
        messagebox.showerror('Erro no filtro', str(err))

    def _on_salvar(self):
        if self.y is None:
            return
        
        # salva direto na pasta onde está este fir_window.py (a pasta Python)
        pasta = os.path.dirname(os.path.abspath(__file__))
        caminho = os.path.join(pasta, self.nome_saida + '.wav')

        try:
            salvar_wav(caminho, self.fs, self.y)
            # salva também a imagem dos gráficos, com o mesmo nome (.png)
            imagem = os.path.splitext(caminho)[0] + '.png'
            self.fig.savefig(imagem, dpi=150, facecolor=self.fig.get_facecolor())
            self.status.set(f'Salvo: {caminho}  e  {imagem}')
        except Exception as e:
            messagebox.showerror('Erro ao salvar', str(e))