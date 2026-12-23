"""Reference values for the `signal` modules. Needs mpmath and NumPy.

    python3 -I misc/tools/references/signal/signal.py [section ...]

Sections: `bessel`, `kaiser`, `gains`, `sinc`, `kernels`, `spectrum`, `peaks`,
`biquad`, `goertzel`, `tones`, `errors`. With none, every section runs. The last
two take under a minute.

Filters are evaluated here as ratios of polynomials in z, a different form from
the integrators in `signal::biquad`, so the two check each other.
"""

import sys

import mpmath as mp
import numpy as np

mp.mp.dps = 40
TAU = 2 * mp.pi
f32 = np.float32


def lit(x):
    """The shortest decimal that rounds to the `f32` nearest `x`."""
    return np.format_float_positional(f32(float(x)), trim="0", unique=True)


def scaled_bessel(x):
    return mp.besseli(0, x) * mp.exp(-x)


def fit(function, degree, low, high):
    """Near-minimax polynomial in t on [low, high], weighted for relative error."""
    nodes = [mp.cos(mp.pi * (j + mp.mpf(1) / 2) / 60) for j in range(60)]
    t = [(low + high) / 2 + (high - low) / 2 * u for u in nodes]
    y = [function(v) for v in t]
    rows = mp.matrix(60, degree + 1)
    for i, v in enumerate(t):
        for k in range(degree + 1):
            rows[i, k] = v**k / y[i]
    # Iteratively reweighted least squares levels the error peaks.
    weights = [mp.mpf(1)] * 60
    for _ in range(12):
        a = mp.matrix(60, degree + 1)
        b = mp.matrix(60, 1)
        for i in range(60):
            for k in range(degree + 1):
                a[i, k] = rows[i, k] * mp.sqrt(weights[i])
            b[i] = mp.sqrt(weights[i])
        c = mp.lu_solve(a.T * a, a.T * b)
        errors = [abs(sum(rows[i, k] * c[k] for k in range(degree + 1)) - 1) for i in range(60)]
        weights = [w * (e / max(errors) + mp.mpf(1) / 20) for w, e in zip(weights, errors)]
    return list(c), max(errors)


def bessel():
    print("# I0(x) for x in [0, 4], in powers of x^2 / 16")
    for degree in (6, 7, 8):
        c, e = fit(lambda t: mp.besseli(0, 4 * mp.sqrt(t)), degree, mp.mpf(0), mp.mpf(1))
        print(degree, mp.nstr(e, 3), [mp.nstr(v, 12) for v in c])
    print("# sqrt(x) exp(-x) I0(x) for x >= 4, in powers of 4 / x")
    limit = 1 / mp.sqrt(TAU)
    tail = lambda t: scaled_bessel(4 / t) * mp.sqrt(4 / t) if t > mp.mpf("0.004") else limit * (1 + t / 32 + 9 * t**2 / 2048 + 225 * t**3 / 196608)
    for degree in (5, 6, 7):
        c, e = fit(tail, degree, mp.mpf(0), mp.mpf(1))
        print(degree, mp.nstr(e, 3), [mp.nstr(v, 12) for v in c])


def kaiser():
    w = lambda p, b: mp.besseli(0, b * mp.sqrt(1 - (2 * mp.mpf(p) - 1) ** 2)) / mp.besseli(0, b)
    for b in ("0", "0.5", "3", "4.5", "8.6", "20", "60"):
        print(b, [lit(w(p, mp.mpf(b))) for p in ("0", "0.0625", "0.125", "0.25", "0.375", "0.5")])


COSINES = {
    "hann": [1, 1],
    "hamming": [54, 46],
    "blackman": [42, 50, 8],
    "blackman_harris": [35875, 48829, 14128, 1168],
    "nuttall": [355768, 487396, 144232, 12604],
    "blackman_nuttall": [3635819, 4891775, 1365995, 106411],
    "flat_top": [215578950, 416631580, 277263158, 83578947, 6947368],
}


def gains():
    """Sums over actual blocks, at the shortest documented length and at 64."""
    for name, a in COSINES.items():
        total = {"flat_top": 10**9}.get(name, sum(a))
        for n in (2 * len(a) - 1, 64):
            w = [sum((-1) ** k * c * mp.cos(TAU * k * i / n) for k, c in enumerate(a)) / total for i in range(n)]
            s, q = sum(w), sum(v * v for v in w)
            print(name, n, lit(s / n), lit(n * q / s**2))


def sinc():
    for x in ("0", "1e-6", "0.25", "0.5", "0.75", "1.0009765625", "1.5", "-2.25", "3.75", "1000.25", "65535.5"):
        v = mp.mpf(float(f32(x)))
        print(x, lit(mp.sinc(mp.pi * v)))


def low(x, f):
    return 2 * f * mp.sinc(TAU * f * x)


def kernels():
    m = mp.mpf
    print("low", [lit(low(m(x), m("0.1"))) for x in ("0", "1", "4.5", "-7")])
    print("high", [lit(mp.sinc(mp.pi * m(x)) - low(m(x), m("0.1"))) for x in ("0", "1", "0.5", "-7")])
    print("band", [lit(low(m(x), m("0.3")) - low(m(x), m("0.1"))) for x in ("0", "1", "4.5", "-7")])
    fl, fh = m(float(f32(0.2))), m(float(f32(0.2001)))
    print("narrow band 0.2 to 0.2001", [lit(low(m(x), fh) - low(m(x), fl)) for x in ("0", "3", "1000")])
    beta = lambda a: 0.1102 * (a - 8.7) if a > 50 else 0.5842 * (a - 21) ** 0.4 + 0.07886 * (a - 21) if a > 21 else 0
    count = lambda a, w: int(np.ceil(max((a - 7.95) / 14.36, 0.9222) / w)) + 1
    print("beta", [(a, lit(beta(a))) for a in (10, 21, 30, 50, 60, 100)])
    print("taps", [(a, w, count(a, w)) for a, w in ((10, 0.1), (30, 0.1), (60, 0.05), (100, 0.02))])


def spectrum():
    print("20 log10", [(x, lit(20 * mp.log10(mp.mpf(x)))) for x in ("0.5", "2", "1000", "1e-5")])
    print("10 log10", [(x, lit(10 * mp.log10(mp.mpf(x)))) for x in ("0.5", "2", "1000", "1e-5")])
    print("10^(d/20)", [(d, lit(mp.mpf(10) ** (mp.mpf(d) / 20))) for d in (6, -3, 0, -60)])
    print("10^(d/10)", [(d, lit(mp.mpf(10) ** (mp.mpf(d) / 10))) for d in (6, -3, 0, -60)])


def polynomial(kind, f, q, gain=0):
    """Numerator and denominator in powers of 1/z, from the bilinear transform."""
    w = TAU * f
    c, s = mp.cos(w), mp.sin(w)
    al, a = s / (2 * q), mp.mpf(10) ** (mp.mpf(gain) / 40)
    r = 2 * mp.sqrt(a) * al
    den = [1 + al, -2 * c, 1 - al]
    num = {
        "low_pass": [(1 - c) / 2, 1 - c, (1 - c) / 2],
        "high_pass": [(1 + c) / 2, -1 - c, (1 + c) / 2],
        "band_pass": [al, 0, -al],
        "notch": [1, -2 * c, 1],
        "all_pass": [1 - al, -2 * c, 1 + al],
        "peaking": [1 + al * a, -2 * c, 1 - al * a],
        "low_shelf": [a * ((a + 1) - (a - 1) * c + r), 2 * a * ((a - 1) - (a + 1) * c), a * ((a + 1) - (a - 1) * c - r)],
        "high_shelf": [a * ((a + 1) + (a - 1) * c + r), -2 * a * ((a - 1) + (a + 1) * c), a * ((a + 1) + (a - 1) * c - r)],
    }[kind]
    if kind == "peaking":
        den = [1 + al / a, -2 * c, 1 - al / a]
    if kind == "low_shelf":
        den = [(a + 1) + (a - 1) * c + r, -2 * ((a - 1) + (a + 1) * c), (a + 1) + (a - 1) * c - r]
    if kind == "high_shelf":
        den = [(a + 1) - (a - 1) * c + r, 2 * ((a - 1) - (a + 1) * c), (a + 1) - (a - 1) * c - r]
    return num, den


def run(num, den, samples):
    x1 = x2 = y1 = y2 = mp.mpf(0)
    out = []
    for x in samples:
        y = (num[0] * x + num[1] * x1 + num[2] * x2 - den[1] * y1 - den[2] * y2) / den[0]
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


KINDS = ["low_pass", "high_pass", "band_pass", "notch", "all_pass", "peaking", "low_shelf", "high_shelf"]


def response(num, den, f):
    z = mp.expj(-TAU * f)
    return (num[0] + num[1] * z + num[2] * z * z) / (den[0] + den[1] * z + den[2] * z * z)


def biquad():
    samples = [1, -0.5, 0.25, 2, 0, 0, -1, 0.75]
    print("# q 2: outputs, then responses at 0, 0.01, 0.05, 0.2 and 0.5")
    cases = [(kind, f, gain) for f, gain in (("0.05", 9), ("0.4", -9)) for kind in KINDS]
    for kind, f, gain in cases:
        print(f"# {kind} at {f}, gain {gain} dB")
        num, den = polynomial(kind, mp.mpf(f), mp.mpf(2), gain)
        print(f'    {{"name": "{kind}", "outputs": {[lit(v) for v in run(num, den, samples)]},'.replace("'", '"'))
        h = [response(num, den, mp.mpf(f)) for f in ("0", "0.01", "0.05", "0.2", "0.5")]
        print(f'     "response": {[[lit(v.real), lit(v.imag)] for v in h]}}},'.replace("'", '"'))
    print("# a constant 1 through a low pass of q 0.70710678, after n samples")
    for f, n in ((mp.mpf(float(f32(1e-3))), 500), (mp.mpf(float(f32(1e-4))), 5000), (mp.mpf(float(f32(1e-5))), 20000)):
        num, den = polynomial("low_pass", f, mp.mpf(float(f32(0.70710678))))
        print(mp.nstr(f, 6), n, lit(run(num, den, [1] * n)[-1]))
    print("# an alternating 1, -1 through a high pass of q 0.70710678, after n samples")
    for f, n in ((0.499, 500), (0.4999, 5000)):
        num, den = polynomial("high_pass", mp.mpf(float(f32(f))), mp.mpf(float(f32(0.70710678))))
        print(f, n, lit(run(num, den, [(-1) ** i for i in range(n)])[-1]))
    print("# low pass response one octave either side of 1e-5")
    num, den = polynomial("low_pass", mp.mpf(float(f32(1e-5))), mp.mpf(float(f32(0.70710678))))
    print([[lit(v.real), lit(v.imag)] for v in (response(num, den, mp.mpf(float(f32(f)))) for f in (5e-6, 2e-5))])
    # In exact arithmetic the integrators' own equations need no special case.
    gains = [(float(np.tan(np.pi * float(f32(f)))), 1 / q) for f, q in ((0.0001, 0.5), (0.49999, 2), (0.3, 4))]
    band = low = largest = 0.0
    for i in range(300000):
        g, k = gains[i % 3]
        x = 1 if bin(i * 0x9E3779B9 & 0xFFFFFFFF).count("1") & 1 else -1
        high = (x - low - (g + k) * band) / (1 + g * (g + k))
        middle = band + g * high
        out = low + g * middle
        band, low = middle + g * high, out + g * middle
        largest = max(largest, abs(out))
    print("largest output while switching filters", lit(largest))
    print("butterworth", [[lit(1 / (2 * mp.cos(mp.pi * (2 * k + 1) / (2 * n)))) for k in range(n // 2)] for n in (2, 4, 6)])


def goertzel():
    samples = [1, -2, 3, 0.5, -1.5, 4, 0.25, -0.75]
    def dft(f, x):
        y = sum(v * mp.expj(-TAU * f * i) for i, v in enumerate(x))
        return y * mp.expj(TAU * f * len(x))
    for f in ("0", "0.125", "0.25", "0.375", "0.5", "0.1", "0.45"):
        y = dft(mp.mpf(float(f32(f))), samples)
        print(f, lit(y.real), lit(y.imag))
    x = [((37 * i + 123) * i % 1009) / 1009 for i in range(4096)]
    print("# 4096 samples of ((37 i + 123) i mod 1009) / 1009; root of the energy", lit(np.sqrt(np.sum(np.square(x)))))
    t = np.fft.fft(x)
    for k in (0, 1, 5, 511, 1025, 2047, 2048):
        print(k, lit(t[k].real), lit(t[k].imag))


def lobe(a, x, n=4096):
    """Relative amplitude at distances `x` from a sinusoid, for a cosine window."""
    i = np.arange(n)
    w = sum((-1) ** k * c * np.cos(2 * np.pi * k * i / n) for k, c in enumerate(a))
    return np.abs([np.sum(w * np.exp(-2j * np.pi * v * i / n)) for v in x]) / w.sum()


def peaks():
    """Peak exponents, the errors they leave, and the values in the tests."""
    distance = np.linspace(0, 0.5, 26)
    for name, a in COSINES.items():
        y = np.array([lobe(a, j - distance) for j in (-1, 0, 1)])
        def worst(p):
            t = 20 * np.log10(y) if p == 0 else y**p
            o = 0.5 * (t[0] - t[2]) / (t[0] - 2 * t[1] + t[2])
            h = t[1] - 0.25 * (t[0] - t[2]) * o
            return np.abs(o - distance).max(), np.abs(h if p == 0 else 20 / p * np.log10(h)).max()
        best = min(np.arange(0.05, 1, 0.001), key=lambda p: worst(p)[0])
        print(name, "exponent %.3f" % best, "decibels: %.1e, %.1e dB; exponent: %.1e, %.1e dB" % (worst(0) + worst(best)))
        print("    sinusoid 0.3 past the centre", [lit(v) for v in lobe(a, np.array([-1.3, -0.3, 0.7]))])


def rotate(k, n, x):
    """`signal::goertzel` in `f32` for every frequency `k / n` at once."""
    f = (k / n).astype(f32)
    quarter = np.round(4 * f)
    rest = (f - f32(0.25) * quarter).astype(float)
    t, s = np.tan(np.pi * rest).astype(f32), np.sin(2 * np.pi * rest).astype(f32)
    u, v = np.zeros_like(f), np.zeros_like(f)
    for i in range(n + 1):
        u = u - t * v
        v = v + s * u
        u = u - t * v
        u, v = np.where(quarter == 1, -v, np.where(quarter == 2, -u, u)), np.where(quarter == 1, u, np.where(quarter == 2, -v, v))
        if i < n:
            u = u + x[i]
    return u.astype(float) + 1j * v


def tones():
    """Goertzel errors for a sinusoid at the measured frequency, and for noise."""
    random = np.random.default_rng(1)
    for n in (1024, 16384):
        k = np.unique(np.concatenate([[1, 2, 3, n // 8 - 1, n // 8 + 1, 3 * n // 8 + 1, 6000 * n // 16384], random.integers(1, n // 2, 1000)]))
        i = np.arange(n)[:, None]
        y = rotate(k, n, np.cos(2 * np.pi * (i * k % n) / n).astype(f32)) / (n / 2)
        phase = np.abs(np.angle(y)).max()
        print(n, "tone: magnitude %.1e, phase %.1e, per sample %.1e" % (np.abs(np.abs(y) - 1).max(), phase, phase / n))
        x = random.uniform(0, 1, n).astype(f32)
        k = np.append(k, [0, n // 2])
        e = np.abs(rotate(k, n, x) - np.fft.fft(x.astype(float))[k]).max()
        print(n, "noise: %.1e of the root of the energy" % (e / np.sqrt(np.sum(x.astype(float) ** 2))))


def integrators(f, x, cast, q=0.70710678):
    """`signal::biquad`'s low pass. `f` and the columns of `x` can be arrays."""
    g = np.tan(np.pi * f)
    inverted = g > 1
    r = np.where(inverted, 1 / g, g).astype(cast)
    k, one, two = np.asarray(1 / q, cast), cast(1), cast(2)
    m = one / (one + r * (r + k))
    s, t = np.zeros_like(r), np.zeros_like(r)
    out = np.empty((len(x), len(f)))
    for i, v in enumerate(x.astype(cast)):
        d = r * (m * ((v - t) - (r + k) * s))
        b = s + d
        e = r * b
        low = t + e
        low2 = m * (v + r * (s + (r + k) * t))
        b2 = m * r * ((v - t) + r * s)
        s, t = np.where(inverted, two * b2 - s, b + d), np.where(inverted, two * low2 - t, low + e)
        out[i] = np.where(inverted, low2, low)
    return out


def five_coefficients(f, x, q=0.70710678):
    w = 2 * np.pi * f
    al = np.sin(w) / (2 * q)
    b = ((1 - np.cos(w)) / 2 / (1 + al)).astype(f32)
    a1, a2 = (-2 * np.cos(w) / (1 + al)).astype(f32), ((1 - al) / (1 + al)).astype(f32)
    s, t = np.zeros_like(b), np.zeros_like(b)
    out = np.empty((len(x), len(f)))
    for i, v in enumerate(x):
        y = b * v + s
        s, t = f32(2) * b * v - a1 * y + t, b * v - a2 * y
        out[i] = y
    return out


def errors():
    """The error table of `signal::biquad`, from `f32` runs on the CPU."""
    random = np.random.default_rng(1)
    f = np.array([1e-5, 1e-4, 1e-3, 1e-2, 0.1, 0.25, 0.3, 0.4, 0.49, 0.499, 0.4999, 0.49999]).astype(f32).astype(float)
    n = 150000
    noise = np.repeat(random.uniform(-1, 1, (n, 1)).astype(f32), len(f), axis=1) + f32(0)
    noise[:, :4] = np.abs(noise[:, :4])
    steady = np.ones((n, len(f)), f32)
    steady[1::2, f > 0.25] = -1
    with np.errstate(all="ignore"):
        worst = [np.abs(a - integrators(f, x, np.float64)).max(axis=0) for x, a in ((noise, integrators(f, noise, f32)), (noise, five_coefficients(f, noise)))]
        q = np.repeat([0.5, 0.70710678, 1, 2], len(f))
        steady = np.tile(steady, 4)
        settled = np.abs(integrators(np.tile(f, 4), steady, f32, q) - integrators(np.tile(f, 4), steady, np.float64, q))
        settled = settled.max(axis=0).reshape(4, -1).max(axis=0)
    print("# noise, noise with five coefficients, then a constant (alternating above 0.25) for the worst q of four")
    for row in zip(f, *worst, settled):
        print("%.6g: %.1e, %.1e, %.1e" % row)


def main():
    sections = [v for k, v in globals().items() if k in SECTIONS]
    chosen = sys.argv[1:]
    for section in sections:
        if not chosen or section.__name__ in chosen:
            print(f"\n== {section.__name__}")
            section()


SECTIONS = ["bessel", "kaiser", "gains", "sinc", "kernels", "spectrum", "peaks", "biquad", "goertzel", "tones", "errors"]

if __name__ == "__main__":
    main()
