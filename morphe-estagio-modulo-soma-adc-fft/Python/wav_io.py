import struct
import wave
import numpy as np

def ler_wav(caminho):
    # devolve (fs, x): x em ponto flutuante, de -1 a +1, primeiro canal
    with open(caminho, 'rb') as f:
        dados = f.read()
    if dados[:4] != b'RIFF' or dados[8:12] != b'WAVE':
        raise ValueError('o arquivo não é um WAV (RIFF/WAVE)')

    pos, fmt, pcm = 12, None, None
    
    while pos + 8 <= len(dados):
        cid = dados[pos:pos + 4]
        tam = struct.unpack('<I', dados[pos + 4:pos + 8])[0]
        corpo = dados[pos + 8:pos + 8 + tam]
        if cid == b'fmt ':
            fmt = corpo
        elif cid == b'data':
            pcm = corpo
        pos += 8 + tam + (tam & 1)

    if fmt is None or pcm is None:
        raise ValueError('WAV sem o chunk fmt ou data')

    cod, canais, fs, _, _, bits = struct.unpack('<HHIIHH', fmt[:16])
    if cod == 0xFFFE and len(fmt) >= 26: # WAVE_FORMAT_EXTENSIBLE
        cod = struct.unpack('<H', fmt[24:26])[0]

    larg = bits // 8
    n = len(pcm) // (larg * canais)
    pcm = pcm[:n * larg * canais]
    if cod == 1 and bits == 8:
        x = (np.frombuffer(pcm, np.uint8).astype(np.float64) - 128.0) / 128.0
    elif cod == 1 and bits == 16:
        x = np.frombuffer(pcm, '<i2').astype(np.float64) / 32768.0
    elif cod == 1 and bits == 24:
        b = np.frombuffer(pcm, np.uint8).reshape(-1, 3).astype(np.int32)
        v = b[:, 0] | (b[:, 1] << 8) | (b[:, 2] << 16)
        v = np.where(v & 0x800000, v - (1 << 24), v)
        x = v.astype(np.float64) / (1 << 23)
    elif cod == 1 and bits == 32:
        x = np.frombuffer(pcm, '<i4').astype(np.float64) / 2147483648.0
    elif cod == 3 and bits == 32:
        x = np.frombuffer(pcm, '<f4').astype(np.float64)
    elif cod == 3 and bits == 64:
        x = np.frombuffer(pcm, '<f8').astype(np.float64)
    else:
        raise ValueError(f'formato não suportado (código {cod}, {bits} bits)')
    
    if canais > 1:
        x = x.reshape(-1, canais)[:, 0]

    return int(fs), x

def salvar_wav(caminho, fs, x):
    # grava x (de -1 a +1) como WAV PCM de 32 bits, mono: cabeçalho válido
    q = np.clip(np.round(np.asarray(x, dtype=np.float64) * 2147483648.0), -2147483648, 2147483647).astype('<i4')
    with wave.open(caminho, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(4)
        w.setframerate(int(fs))
        w.writeframes(q.tobytes())

