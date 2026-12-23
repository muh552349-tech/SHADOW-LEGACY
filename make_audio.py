import math, random, struct, wave
R = 22050
TAU = 2 * math.pi
rnd = random.Random(5)

def noise(n): return [rnd.random() * 2 - 1 for _ in range(n)]
def lowpass(x, cut):
    a = 1 - math.exp(-TAU * cut / R); y = 0.0; out = []
    for v in x:
        y += a * (v - y); out.append(y)
    return out
def highpass(x, cut): return [a - b for a, b in zip(x, lowpass(x, cut))]
def band(x, f0, f1, q):
    low = bp = 0.0; out = []
    for i, v in enumerate(x):
        f = f0 + (f1 - f0) * i / len(x)
        k = 2 * math.sin(math.pi * f / R); low += k * bp; high = v - low - bp / q; bp += k * high; out.append(bp / q)
    return out
def save(name, x, drive=1.2):
    peak = max(1e-6, max(map(abs, x))); norm = math.tanh(drive)
    with wave.open('assets/' + name + '.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b''.join(struct.pack('<h', int(math.tanh(v / peak * drive) / norm * 29000)) for v in x))
def room(x, fb=.6):
    out = x + [0.0] * int(R * .3)
    for d in (.031, .043, .057):
        n = int(R * d)
        for i in range(n, len(out)):
            out[i] += out[i - n] * fb * .45
    return out
def gen(sec, fn): return [fn(i / R) for i in range(int(R * sec))]
def mix(*parts):
    n = max(len(p) for p in parts); out = [0.0] * n
    for p in parts:
        for i, v in enumerate(p): out[i] += v
    return out

# effects
sw = band(noise(int(R * .22)), 600, 3200, 2.5)
save('swing', [v * math.sin(math.pi * i / len(sw)) ** 2 for i, v in enumerate(sw)])
save('hit', room(mix(gen(.18, lambda t: math.sin(TAU * (110 - 250 * t) * t) * math.exp(-t * 22) * 1.4),
                     [v * math.exp(-i / R * 45) for i, v in enumerate(highpass(noise(int(R * .15)), 1800))]), .35), 2.0)
save('jump', [v * math.sin(math.pi * i / (R * .18)) * .8 for i, v in enumerate(band(noise(int(R * .18)), 250, 900, 1.5))])
save('hurt', gen(.3, lambda t: (math.sin(TAU * (190 - 260 * t) * t) + .4 * (rnd.random() - .5)) * math.exp(-t * 11)), 2.0)
crack = highpass(noise(int(R * .7)), 900)
save('thunder', room(mix([v * math.exp(-i / R * 9) * (1 if rnd.random() < .5 else .2) for i, v in enumerate(crack)],
                         [v * math.exp(-i / R * 3) * 6 for i, v in enumerate(lowpass(noise(int(R * .9)), 160))])), 1.8)
fire = band(noise(int(R * .9)), 900, 180, 1.1)
save('fire', room([v * min(1, i / R * 12) * math.exp(-i / R * 3.5) + (rnd.random() - .5) * .9 * (rnd.random() < .006) for i, v in enumerate(fire)]))
save('arrow', room(mix(gen(.35, lambda t: math.sin(TAU * (1400 - 1800 * t) * t) * math.exp(-t * 14) * .5),
                       [v * math.exp(-i / R * 10) for i, v in enumerate(band(noise(int(R * .35)), 4000, 1500, 3))])))
save('void', room(gen(.9, lambda t: math.sin(TAU * 70 * t + 6 * math.sin(TAU * 11 * t)) * math.sin(math.pi * t / .9) + .3 * math.sin(TAU * (300 + 500 * t) * t) * math.exp(-t * 3))))
save('roar', room(mix(gen(1.4, lambda t: math.tanh(4 * (((t * (62 + 9 * math.sin(TAU * 5 * t))) % 1) - .5)) * math.sin(math.pi * t / 1.4)),
                      [v * math.sin(math.pi * i / (R * 1.4)) * 1.5 for i, v in enumerate(band(noise(int(R * 1.4)), 500, 220, 2))]), .75), 1.6)
save('click', [v * math.exp(-i / R * 90) for i, v in enumerate(band(noise(int(R * .07)), 1800, 1200, 6))])

def hz(m): return 440 * 2 ** ((m - 69) / 12)
def strings(m, sec, cut=1500):
    f = hz(m); x = []
    for i in range(int(R * sec)):
        t = i / R; vib = 1 + .004 * math.sin(TAU * 5.3 * t)
        x.append(sum((t * f * d * vib) % 1 - .5 for d in (.995, 1.0, 1.006)) * min(1, t * 6) * min(1, (sec - t) * 6))
    return lowpass(lowpass(x, cut), cut * 1.5)
def choir(m, sec):
    f = hz(m)
    raw = gen(sec, lambda t: sum((t * f * d) % 1 - .5 for d in (.993, 1.001, 1.009)) * min(1, t * 1.5) * min(1, (sec - t) * 2))
    a = band(raw, 700, 700, 4); b = band(raw, 1100, 1100, 6)
    return [x + y * .6 for x, y in zip(a, b)]
def drum(low, sec, snap):
    n = noise(int(R * sec)); body = lowpass(n, 900)
    p = 0.0; out = []
    for i in range(len(n)):
        t = i / R; p += TAU * (low + low * .9 * math.exp(-t * 30)) / R
        out.append(math.sin(p) * math.exp(-t * 7) + body[i] * math.exp(-t * 35) * snap)
    return out

def music(name, bpm, chords, pattern, hits, sing):
    beat = 60 / bpm; bars = len(chords) * 2; n = int(R * beat * 4 * bars); out = [0.0] * n
    cache = {}
    def get(key, fn):
        if key not in cache: cache[key] = fn()
        return cache[key]
    def put(at, s, vol):
        a = int(at * R)
        for i, v in enumerate(s): out[(a + i) % n] += v * vol
    big = drum(52, .8, .8); small = drum(95, .35, 1.2)
    for bar in range(bars):
        root, third, fifth = chords[bar % len(chords)]; t0 = bar * beat * 4
        for m in (root, fifth, root + 12):
            put(t0, get(('s', m), lambda: strings(m, beat * 4.1, 900)), .22)
        if sing and bar >= len(chords) // 2:
            for m in (third + 12, fifth + 12):
                put(t0, get(('c', m), lambda: choir(m, beat * 4.2)), .2)
        tones = (root + 12, third + 12, fifth + 12, root + 24)
        for i, p in enumerate(pattern):
            if p is None: continue
            m = tones[p]
            put(t0 + i * beat / 2, get(('o', m), lambda: strings(m, beat * .42, 2600)), .28)
        for at, kind in hits:
            put(t0 + at * beat, big if kind == 0 else small, .9 if kind == 0 else .4)
    wet = out[:]
    for d in (.089, .127, .173):
        k = int(R * d)
        for i in range(n): wet[i] += out[i - k] * .18
    save(name, wet, 1.4)

D = (38, 41, 45); Bb = (34, 38, 41); G = (31, 34, 38); A = (33, 37, 40); C = (36, 40, 43)
music('menu', 70, [D, Bb, G, A], [0, None, 2, None, 1, None, None, None], [(0, 0)], True)
music('battle', 128, [D, D, Bb, C], [0, 0, 2, 0, 1, 0, 2, 3], [(0, 0), (1.5, 1), (2, 0), (3, 1), (3.5, 1)], False)
music('boss', 150, [D, Bb, G, A], [0, 3, 0, 2, 0, 3, 1, 2], [(0, 0), (.75, 1), (1.5, 0), (2, 0), (2.5, 1), (3, 0), (3.25, 1), (3.5, 1), (3.75, 1)], True)
