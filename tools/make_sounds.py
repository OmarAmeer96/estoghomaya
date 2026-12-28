#!/usr/bin/env python3
"""Cuts and mixes recorded CC0 sounds into assets/sounds/*.ogg. make_sounds.py FOLDER, where FOLDER holds clones of
github.com/Robj1925/free-sfx-library, Boyquotes/kenney-impact-sounds-for-godot, Boyquotes/kenney-rpg-audio-for-godot and Calinou/kenney-interface-sounds."""
import glob, os, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly, fftconvolve
SRC = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sounds"); os.makedirs(OUT, exist_ok=True); SR = 44100
L = f"{SRC}/free-sfx-library/sounds/lavender-cc0-sounds/"; R = np.random.default_rng(3)
def find(n):
    for p in (f"{L}{n}", f"{SRC}/kenney-impact-sounds-for-godot/**/{n}", f"{SRC}/kenney-rpg-audio-for-godot/**/{n}", f"{SRC}/kenney-interface-sounds/**/{n}"):
        g = sorted(glob.glob(glob.escape(p) if p.startswith(L) else p, recursive=True))
        if g: return g[0]
    raise SystemExit("missing " + n)
def rd(n, speed=1.):
    """One recording, mono, silence cut from its start. speed 2: twice as fast and an octave higher."""
    a, r = sf.read(find(n), always_2d=True); a = a.mean(1); a = resample_poly(a, 1000, max(1, round(r / SR * speed * 1000))); k = np.abs(a) > np.abs(a).max() * .03; i = max(0, np.argmax(k) - 60); return a[i:]
def cut(a, start=0., long=None, out=.03, inn=.002):
    a = a[int(start * SR):][: int(long * SR) if long else None].copy(); n = min(len(a), int(out * SR)); a[-n:] *= np.linspace(1, 0, n) ** 1.5; m = min(len(a), int(inn * SR)); a[:m] *= np.linspace(0, 1, m); return a
def low(a, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), a)
def high(a, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), a)
def mix(*ps):
    """(sound, volume, seconds later) ..."""
    n = max(len(a) + int(t * SR) for a, v, t in ps); m = np.zeros(n)
    for a, v, t in ps: i = int(t * SR); m[i:i + len(a)] += a / max(1e-6, np.abs(a).max()) * v
    return m
def save(n, a, peak=.8): a = a / max(1e-6, np.abs(a).max()) * peak; sf.write(f"{OUT}/{n}.ogg", a.astype(np.float32), SR, format="OGG", subtype="VORBIS")
def five(name, src, f=lambda a, i: a, n=5, first=0):
    for i in range(n): save(f"{name}_{i + 1}", f(rd(src % (i + first)), i))
im = lambda k: f"impact_{k}_%03d.*"
def have(k): return find(f"impact_{k}_1.ogg")
# --- a dart hits ---
five("hit_tin", im("tin_medium"), lambda a, i: cut(a, 0, .5)); five("hit_metal", im("metal_medium"), lambda a, i: cut(a, 0, .5)); five("hit_glass", im("glass_light"), lambda a, i: cut(a, 0, .5)); five("hit_wood", im("wood_light"), lambda a, i: cut(a, 0, .4))
five("hit_cardboard", im("soft_medium"), lambda a, i: mix((cut(high(a, 90), 0, .3), 1, 0), (cut(low(rd(im("plank_medium") % i, .8), 900), 0, .16), .55, 0)))
five("hit_sack", im("soft_heavy"), lambda a, i: mix((cut(low(a, 1500), 0, .4), 1, 0), (cut(rd(f"cloth_{i % 4 + 1}.ogg"), 0, .25), .25, .01)))
five("hit_wall", im("generic_light"), lambda a, i: cut(low(a, 3500), 0, .35)); five("hit_floor", im("plate_light"), lambda a, i: cut(a, 0, .35))
# --- landing ---
five("land_tin", im("tin_medium"), lambda a, i: mix((cut(rd(im("tin_medium") % i, .8), 0, .45), 1, 0), (cut(rd(im("metal_light") % i), 0, .3), .3, .05)), 3)
five("land_glass", im("glass_medium"), lambda a, i: cut(a, 0, .4), 3); five("land_wood", im("wood_medium"), lambda a, i: cut(a, 0, .5), 3); five("land_cardboard", im("punch_medium"), lambda a, i: cut(low(a, 1800), 0, .3), 3); five("land_sack", im("soft_heavy"), lambda a, i: cut(low(rd(im("soft_heavy") % i, .85), 1200), 0, .5), 3)
# --- the robot ---
for i in range(4): save(f"shoot_{i + 1}", mix((cut(rd(f"bb - Smol Mechanisms (May 2021)/Spring Loaded Plastic {i + 1}.wav", 1.1), 0, .22), 1, 0), (cut(rd(f"bb - Bottle Plops (Apr 2021)/Plop - Airy {i + 1}.wav", 1.2), 0, .14), .6, .004), (cut(rd(f"100-CC0-SFX/spring_0{i + 2}.ogg", 1.3), 0, .3), .28, .02)))
for i in range(5): save(f"step_{i + 1}", mix((cut(rd(im("metal_light") % i, 1.25), 0, .10), .6, 0), (cut(low(rd(im("tin_medium") % i, 1.1), 2400), 0, .12), .8, .004), (cut(rd(f"bb - Smol Mechanisms (May 2021)/Click Button {i % 4 + 1}.wav"), 0, .05), .35, .07)))
def clicks(times, src, speed):
    ps = []
    for k, (t, s) in enumerate(times): ps.append((cut(rd(src % (k % 3 + 1), s * speed), 0, .07), .7 + .3 * R.random(), t))
    return mix(*ps)
t = 0; ts = []; gap = .035
while t < 2.6: ts.append((t, max(.45, 1.15 - t * .27))); t += gap; gap *= 1.085
save("wind_down", mix((clicks(ts, "bb - Smol Mechanisms (May 2021)/Click Button %d.wav", 1.2), .8, 0), (cut(rd("100-CC0-SFX/spring_05.ogg", .7), 0, 1.2, .5), .3, .2), (cut(rd("bb - Slide Whistle (Aug 2021)/Tone Drop Fast.wav", .55), 0, 1.6, .5), .16, .5), (cut(rd(im("metal_light") % 2, .7), 0, .4), .5, 2.6)))
r = rd("bb - Smol Mechanisms (May 2021)/Ratchet Muted 1.wav", 1.1); save("wind_up", mix((cut(r, 0, .42, .02), .9, 0), (cut(rd("bb - Smol Mechanisms (May 2021)/Ratchet Muted 2.wav", 1.15), 0, .42, .02), .9, .5), (cut(rd("bb - Smol Mechanisms (May 2021)/Ratchet Muted 3.wav", 1.2), 0, .45, .05), 1., 1.0)))
# --- hiders ---
d = rd("Micro Pack - Small Can/Small Can - Drag on Tile.wav"); n = max(1, int((len(d) / SR - .5) / .5))
for i in range(5): save(f"scrape_{i + 1}", mix((cut(low(d, 5200), (i % n) * .5, .34, .12, .05), .8, 0), (cut(low(rd(f"cloth_{i % 4 + 1}.ogg", .8), 2500), 0, .3, .1, .03), .5, 0)))
for i, (w, k) in enumerate((("Quick Rise", .8), ("Quick High", .7), ("Quick Rise 2", .8), ("Fast Rise", .75))): save(f"whistle_{i + 1}", cut(rd(f"bb - Slide Whistle (Aug 2021)/{w}.wav"), 0, k, .15, .01))
for i in range(3): save(f"become_{i + 1}", mix((cut(rd(f"cloth_{i + 1}.ogg", 1.2), 0, .28, .1), .5, 0), (cut(rd(f"bb - Bottle Plops (Apr 2021)/Plop - Viscous {i + 1}.wav"), 0, .2), .9, .05)))
save("lock", mix((cut(rd("metal_latch.ogg"), 0, .25), .8, 0), (cut(rd(im("wood_light") % 2), 0, .15), .5, .02)))
for i in range(2): save(f"found_{i + 1}", mix((cut(rd(im("punch_heavy") % i), 0, .5), 1, 0), (cut(rd(f"100-CC0-SFX/spring_0{i + 6}.ogg"), 0, 1.0, .3), .5, .05), (cut(rd("cloth_4.ogg", .7), 0, .6, .3), .5, .03), (cut(rd(im("tin_medium") % (i + 2), .9), 0, .5), .4, .30)))
save("box", mix((cut(low(rd(im("soft_heavy") % 1, .6), 1500), 0, .7, .3), 1, 0), (cut(rd("cloth_2.ogg", .6), 0, .9, .3), .6, .02), (cut(low(rd(im("plank_medium") % 2, .6), 1600), 0, .5), .7, .16)))
# --- for the player only ---
save("tick", cut(rd("bb - Smol Mechanisms (May 2021)/Click Button 2.wav"), 0, .08)); save("no", mix((cut(rd(im("wood_light") % 3, .8), 0, .12), 1, 0), (cut(rd(im("wood_light") % 4, .7), 0, .2), .9, .11)))
save("mark", mix((cut(rd(im("bell_heavy") % 1, 2.4), 0, .35, .2), .8, 0), (cut(rd(im("tin_medium") % 1, 1.6), 0, .12), .6, 0)))
for i in range(3): save(f"button_{i + 1}", mix((cut(rd(f"bb - Books Paper Writing (Jan 2021)/Softcover Tap {i % 2 + 1}.wav", 1.1 + i * .05), 0, .12), 1, 0), (cut(rd("bb - Books Paper Writing (Jan 2021)/Pen Cap Clicks 1.wav"), 0, .04), .2, 0)))
for i in range(3): save(f"page_{i + 1}", cut(rd(f"bb - Books Paper Writing (Jan 2021)/Page Turn {i + 1}.wav", 1.15), 0, .6, .2))
save("stamp", mix((cut(rd(im("wood_heavy") % 1), 0, .3), 1, 0), (cut(rd("bb - Books Paper Writing (Jan 2021)/Hardcover Tap 1.wav", .8), 0, .25), .8, .01)))
bell = lambda s, k=3: cut(rd(im("bell_heavy") % k, s), 0, 1.2, .8)
save("win", mix((bell(1.5), .7, 0), (bell(1.89), .7, .16), (bell(2.25), .7, .32), (bell(3.0), .8, .48), (cut(rd("bb - Slide Whistle (Aug 2021)/Fast Rise.wav"), 0, .8, .2), .28, .1)))
save("lose", mix((bell(1.5), .7, 0), (bell(1.26), .7, .22), (bell(1.12), .8, .46), (cut(rd("bb - Slide Whistle (Aug 2021)/Wobble Fall.wav"), 0, 1.4, .3), .3, .3)))
# --- the shop itself, without an audible seam ---
def loop(n, src, long, f):
    a = f(rd(src)); a = a[int(.5 * SR):]; x = int(1.5 * SR); long = min(long, len(a) / SR - 1.6); m = int(long * SR); b = a[:m].copy(); w = np.linspace(0, 1, x); b[:x] = a[:x] * np.sqrt(w) + a[m:m + x] * np.sqrt(1 - w); save(n, b, .5)
F = "bb - Fans and Drones (Jul 2021)/"; loop("hum_fridge", F + "Refridgerator.wav", 9, lambda a: low(a, 3000)); loop("hum_fan", F + "Small Fan.wav", 9, lambda a: low(a, 2600)); loop("hum_street", F + "Outside.wav", 24, lambda a: low(high(a, 80), 3200))
print(len(os.listdir(OUT)), "files", sum(os.path.getsize(f"{OUT}/{f}") for f in os.listdir(OUT)) // 1024, "kB")
