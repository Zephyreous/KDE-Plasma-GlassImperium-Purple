# v4: numpy, más detalle. Película fina (arcoíris), reflejo de entorno, anti-alias y bloom barato.
# Uso: python3 -I ribbon_v4.py <salida_dir> [i_inicio i_fin] ; env W,H para pruebas.
import sys, os, math
import numpy as np
from PIL import Image, ImageFilter
from multiprocessing import Pool

OUT = sys.argv[1]
W = int(os.environ.get("W", 1920)); H = int(os.environ.get("H", 1080))
N = 360

x = np.linspace(0, 1, W, dtype=np.float32)[None, :]
y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
X = np.broadcast_to(x, (H, W))
Y = np.broadcast_to(y, (H, W))

def centre(t, ph):
    return (0.62 - 0.30 * t + 0.07 * np.sin(t * 6.2 + 0.4 + ph) + 0.03 * np.sin(t * 15.0 + ph * 2.0))

def thick(t, ph):
    return 0.055 + 0.075 * t + 0.012 * np.sin(t * 9.0 + ph)

def strand(off, sc, p0, tw, ph):
    yc = centre(X, ph) + off * np.sin(X * 4.0 + p0 + ph)
    th = thick(X, ph) * sc * (1.0 + 0.25 * np.sin(X * 10.0 + tw + ph))
    d = (Y - yc) / th
    return np.sqrt(np.clip(1.0 - d * d, 0.0, 1.0)), d

def frame(i):
    ph = 2 * math.pi * i / N
    h1, d1 = strand(0.0, 1.0, 0.0, 0.0, ph)
    h2, _ = strand(0.11, 0.42, 1.2, 2.0, ph)
    h3, _ = strand(-0.09, 0.30, 2.6, 4.0, ph)
    h = np.maximum(h1, np.maximum(h2, h3))
    cov = np.clip(h * 6.0, 0, 1)                      # borde suave (anti-alias)

    gy, gx = np.gradient(h * 0.09)
    nx, ny = -gx * W / 6, -gy * H / 6
    nz = np.ones_like(h)
    L = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx, ny, nz = nx / L, ny / L, nz / L

    # Vista: cámara mirando hacia -z. Reflejo de entorno: vector reflejado R.
    vx, vy, vz = 0.0, 0.0, 1.0
    dot = nx * vx + ny * vy + nz * vz
    rx, ry, rz = 2 * dot * nx - vx, 2 * dot * ny - vy, 2 * dot * nz - vz
    # Entorno: horizonte azul arriba, rojo abajo, negro en el centro (como la referencia).
    env_t = np.clip(0.5 + 0.5 * ry, 0, 1)
    env = (env_t[..., None] * np.array([0.10, 0.35, 1.0]) + (1 - env_t)[..., None] * np.array([1.0, 0.18, 0.32]))
    env *= (0.25 + 0.75 * np.clip(np.abs(rx) * 1.5, 0, 1))[..., None]

    # Película fina: color iridiscente según el ángulo (interferencia por canal).
    opd = 420.0 * (1.0 / np.maximum(nz, 0.2)) + 60.0 * np.sin(X * 6.0 + ph)
    film = 0.5 + 0.5 * np.stack([np.cos(2 * np.pi * opd / 650.0),
                                 np.cos(2 * np.pi * opd / 530.0),
                                 np.cos(2 * np.pi * opd / 450.0)], -1)

    Lx, Ly, Lz = -0.45, -0.6, 0.66
    ln = math.sqrt(Lx * Lx + Ly * Ly + Lz * Lz)
    ndl = np.clip((nx * Lx + ny * Ly + nz * Lz) / ln, 0, 1)
    spec = ndl ** 140
    fres = (1.0 - nz) ** 4

    col = env * 0.70 + film * (0.04 + 0.16 * ndl[..., None]) \
          + fres[..., None] * np.array([0.20, 0.40, 1.0]) + spec[..., None] * 1.6

    edge = np.exp(-((np.abs(d1) - 0.90) / 0.018) ** 2)
    col += edge[..., None] * 0.9
    yred = centre(X, ph) + 0.14
    red = np.exp(-((Y - yred) / 0.018) ** 2) * (1.0 - X) ** 1.5
    col += red[..., None] * np.array([1.0, 0.20, 0.30]) * 0.95

    col *= cov[..., None]
    col = np.clip(col, 0, 1)

    img = Image.fromarray((col * 255).astype(np.uint8), "RGB")
    glow = img.resize((W // 4, H // 4), Image.BILINEAR).filter(ImageFilter.GaussianBlur(10)).resize((W, H), Image.BILINEAR)
    out = np.clip(np.asarray(img, np.float32) + 0.35 * np.asarray(glow, np.float32), 0, 255).astype(np.uint8)
    Image.fromarray(out, "RGB").save(f"{OUT}/f{i:04d}.png")
    return i

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    frames = range(N)
    if len(sys.argv) >= 4:
        frames = range(int(sys.argv[2]), int(sys.argv[3]))
    with Pool(max(1, os.cpu_count() - 1)) as p:
        for _ in p.imap_unordered(frame, frames):
            pass
    print("done", len(frames))
