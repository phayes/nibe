"""Reference integrals, fits and error figures for `light::ggx_energy`.

The functions of `src/shaders/light/ggx_energy.wesl.j2` replace integrals of the GGX
highlight with fitted formulas. This script computes those integrals directly, and:

- checks the integrals against a closed form and against a second method;
- measures the errors that the documentation states, for the formulas in the shader;
- prints the expected values of `src/shaders/light/ggx_energy.test.wesl.j2`;
- with `fit`, derives the coefficients again from the integrals;
- with `simulate`, compares the added light with a simulation of every bounce.

Needs NumPy, and SciPy for `fit`. Each command takes about ten seconds:

    python3 -I misc/tools/references/light/ggx_energy.py
    python3 -I misc/tools/references/light/ggx_energy.py fit
    python3 -I misc/tools/references/light/ggx_energy.py simulate

Notation: `mu` is the view cosine and `a` the GGX width. For the highlight D G2 / (4 n.l n.v),

    E(mu, a) = integral of highlight * n.l          over light directions
    B(mu, a) = integral of highlight * n.l * (1 - v.h)^5

With Schlick's Fresnel term the highlight reflects f0 E + (1 - f0) B.
"""

import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

NODES, WEIGHTS = np.polynomial.legendre.leggauss(12)


# Integrals


def panels(edges):
    """Gauss-Legendre nodes and weights on each interval between `edges`."""
    half, middle = np.diff(edges) / 2, (edges[1:] + edges[:-1]) / 2
    return (middle[:, None] + half[:, None] * NODES).ravel(), (half[:, None] * WEIGHTS).ravel()


def graded(count, ratio):
    """Nodes on [0, 1] that crowd geometrically towards both ends."""
    inner = 0.5 * ratio ** np.arange(count, -1, -1.0)
    return panels(np.concatenate(([0], inner, 1 - inner[-2::-1], [1])))


def integrals(mu, a, count=20, ratio=0.36, azimuths=6):
    """Return E, B and E again, the last from quadrature in azimuth.

    With light angle t, view angle v and azimuth f from the mirror direction, the
    squared cosine of the half vector makes D a ratio of linear functions of cos f. Its
    azimuth integral therefore has a closed form, which gives E as a single integral.
    """
    view = np.arccos(mu)
    x, w = graded(count, ratio)
    spans = [(lo, hi) for lo, hi in ((0, view), (view, np.pi / 2)) if hi - lo > 1e-14]
    t = np.concatenate([lo + (hi - lo) * x for lo, hi in spans])
    w = np.concatenate([(hi - lo) * w for lo, hi in spans])

    # Visibility G2 / (4 n.l n.v).
    light = np.maximum(np.cos(t), 0)
    root_v = np.sqrt(mu * mu + a * a * np.sin(view) ** 2)
    root_l = np.sqrt(light * light + a * a * np.sin(t) ** 2)
    outer = 0.5 / (light * root_v + mu * root_l) * light * np.sin(t) * w

    # D = a^2 / pi * (X / Y)^2, where X = 1 + l.v and Y runs from `low` at the mirror
    # azimuth to `high` opposite. Half-angle forms avoid cancellation at small widths.
    cos2_sum, sin2_sum = np.cos((view + t) / 2) ** 2, np.sin((view + t) / 2) ** 2
    cos2_diff, sin2_diff = np.cos((view - t) / 2) ** 2, np.sin((view - t) / 2) ** 2
    high = 2 * cos2_diff * (sin2_sum + a * a * cos2_sum)
    low = 2 * cos2_sum * (sin2_diff + a * a * cos2_diff)

    # Closed form in azimuth.
    k, geometric, middle = (1 - a * a) * 2 * cos2_sum * cos2_diff, np.sqrt(high * low), (high + low) / 2
    closed = 2 * a * a * (1 + 2 * k / geometric + k * k * middle / geometric**3)

    # Quadrature in azimuth, with nodes crowded around the mirror direction.
    width = np.sqrt(low / high)[:, None]
    top = np.arcsinh(np.pi / width)
    y, yw = panels(np.linspace(0, 1, azimuths + 1))
    s2 = np.sin(width * np.sinh(top * y) / 2) ** 2
    df = 2 * width * np.cosh(top * y) * top * yw
    X = 2 * cos2_sum[:, None] + 2 * (cos2_diff - cos2_sum)[:, None] * s2
    Y = low[:, None] + (high - low)[:, None] * s2
    density = a * a / np.pi * (X / Y) ** 2 * df
    schlick = (1 - np.sqrt(np.clip(X / 2, 0, 1))) ** 5
    return (closed * outer).sum(), ((density * schlick).sum(1) * outer).sum(), (density.sum(1) * outer).sum()


def average_nodes():
    """Nodes in mu and weights that average over the hemisphere, resolving mu near a."""
    mu, w = panels(np.concatenate(([0], 4.0 ** np.arange(-13, 1))))
    return mu, 2 * mu * w


# The shader's formulas

LOSS = [8.7861, -0.43135, -3.9064, 1.7391, 3.4752, -2.1467, -1.2493, 3.0723, 3.7219, 0.19909, -0.97622]
SCHLICK = [1.0088, 1.2976, 2.2589, -0.46447, -1.1189, -0.6861, 0.36824, -2.9024, 3.951, 1.2715]
LOSS_AVERAGE = [-0.050429, -1.2142, 0.38002, 0.26159]
SCHLICK_AVERAGE = [0.047388, 0.064861, 2.228, 32.6]

# How often light is lost after a later bounce, relative to its first. Chosen with
# `simulate`, which compares the total with a simulation of every bounce.
LATER_LOSS_FACTOR = 2 / 3

# Exponents (i, j) of mu^(i/2) a^(j/2) for each coefficient. The first group belongs to
# the numerator. LOSS multiplies a^2 mu (1 + numerator) / denominator. SCHLICK gives the
# squared effective cosine, numerator / (1 + denominator).
LOSS_TERMS = [(0, 4), (1, 0), (1, 4)], [(6, 0), (0, 6), (0, 7), (7, 0), (1, 9), (1, 5), (3, 3), (5, 5)]
SCHLICK_TERMS = [(4, 0), (0, 3), (1, 3), (5, 1), (1, 4), (1, 2), (3, 1)], [(2, 2), (0, 2), (0, 4)]


def terms(powers, mu, a):
    s, r = np.sqrt(mu), np.sqrt(a)
    return np.stack([s**i * r**j for i, j in powers], -1)


def loss(mu, a, c=LOSS):
    """Fitted 1 - E."""
    a = np.maximum(a, 2.0**-20)
    top, bottom = LOSS_TERMS
    return a * a * mu * (1 + terms(top, mu, a) @ c[:3]) / (terms(bottom, mu, a) @ c[3:])


def schlick_weight(mu, a, c=SCHLICK):
    """Fitted B / E."""
    top, bottom = SCHLICK_TERMS
    square = (terms(top, mu, a) @ c[:7]) / (1 + terms(bottom, mu, a) @ c[7:])
    return (1 - np.sqrt(np.clip(square, 0, 1))) ** 5


def loss_average(a, c=LOSS_AVERAGE):
    """Fitted average of 1 - E. It grows as a^2 log(1/a) at small widths."""
    a = np.maximum(a, 2.0**-20)
    return a * a * (c[0] + c[1] * np.log(a) + c[2] * np.sqrt(a) + c[3] * a)


def schlick_average(a, c=SCHLICK_AVERAGE):
    return (c[0] + c[1] * a) / (1 + c[2] * a + c[3] * a * a)


def share(f0, loss_avg):
    """Average Fresnel reflectance, and the share of the lost light that returns."""
    fresnel, staying = (1 + 20 * f0) / 21, LATER_LOSS_FACTOR * loss_avg
    return fresnel, fresnel * (1 - staying) / (1 - fresnel * staying)


def through(f0, loss_avg, lost, schlick):
    """Light that both highlights let through, divided by 1 - f0. `schlick` is B."""
    fresnel, staying = (1 + 20 * f0) / 21, LATER_LOSS_FACTOR * loss_avg
    absorbed = 20 / 21 * (1 + (1 - staying) * fresnel) / (1 - fresnel * staying)
    return 1 - lost - schlick + absorbed * lost


# Tables


def table_row(job):
    mu, a = job
    with np.errstate(all="ignore"):
        return [integrals(m, a)[:2] for m in mu]


def table(mu, widths):
    """Return E and B with one row per width."""
    with ProcessPoolExecutor(4) as pool:
        rows = np.array(list(pool.map(table_row, [(mu, a) for a in widths])))
    return rows[..., 0], rows[..., 1]


def check_integrals():
    closed = max(abs(integrals(m, 1.0)[0] - 1 + m * np.log1p(1 / m)) for m in (1e-4, 0.01, 0.1, 0.5, 1.0))
    print(f"E at width 1 against 1 - mu ln(1 + 1/mu): {closed:.1e}")
    worst = 0
    for a in (0.001, 0.03, 0.3, 0.8):
        for m in (0.0, 0.001, 0.05, 0.4, 1.0):
            coarse, fine = integrals(m, a), integrals(m, a, 28, 0.45, 10)
            worst = max(worst, abs(coarse[0] - coarse[2]), *(abs(p - q) for p, q in zip(coarse, fine)))
    print(f"between azimuth methods and node counts: {worst:.1e}")


def measure():
    """Print the largest error behind each figure in the documentation."""
    mu, w = average_nodes()
    mu, w = np.append(mu, 1.0), np.append(w, 0.0)
    widths = np.sort(np.concatenate((np.geomspace(2.0**-20, 1, 34), np.linspace(0.23, 0.97, 14) ** 2)))
    E, B = table(mu, widths)
    fit_loss = np.stack([loss(mu, a) for a in widths])
    fit_b = (1 - fit_loss) * np.stack([schlick_weight(mu, a) for a in widths])
    avg = loss_average(widths)

    print(f"albedo: max {abs(1 - fit_loss - E).max():.4f}, rms {np.sqrt(((1 - fit_loss - E) ** 2).mean()):.4f}")
    print(f"Schlick part: max {abs(fit_b - B).max():.4f}, rms {np.sqrt(((fit_b - B) ** 2).mean()):.4f}")
    print(f"average albedo: max {abs(1 - avg - E @ w).max():.4f}")
    print(f"lowest albedo at width 2^-20: {1 - fit_loss[0].max():.4f} at mu {mu[fit_loss[0].argmax()]:.2e}")
    print(f"brightest added light of a white surface at width 0.001: {loss(mu, 0.001).max() ** 2 / loss_average(0.001) / np.pi:.0f}")

    # Relative error of the added lobe at one pair of cosines.
    cosines = np.linspace(0.05, 1, 25)
    some = (0.01, 0.09, 0.25, 0.32, 0.4, 0.5, 0.64, 0.8, 1.0)
    exact_average = 1 - table(mu, some)[0] @ w
    for a, lost, lost_average in zip(some, 1 - table(cosines, some)[0], exact_average):
        ratio = loss(cosines, a) / lost
        error = abs(np.outer(ratio, ratio) * lost_average / loss_average(a) - 1)
        print(f"added lobe at width {a}: relative error up to {error.max():.3f}")

    # The light the added lobe reflects at each view, integrated as the shader evaluates it.
    lobe = fit_loss * ((fit_loss @ w) / avg)[:, None]
    exact_avg = 1 - E @ w
    for f0 in (1.0, 0.8, 0.5, 0.04, 0.0):
        fresnel, back = share(f0, avg)
        highlight = f0 * E + (1 - f0) * B + (fresnel * back)[:, None] * lobe

        # The matte base with a white albedo.
        passed = through(f0, avg[:, None], fit_loss, fit_b)
        passed_avg = through(f0, avg, avg, schlick_average(widths))
        total = highlight + (1 - f0) * passed * ((passed @ w) / passed_avg)[:, None]

        # The scale and base weight, against the same formulas with exact integrals.
        factor = 1 + back[:, None] * fit_loss / (1 - fit_loss)
        factor_error = abs(factor - 1 - share(f0, exact_avg)[1][:, None] * (1 - E) / E).max()
        scaled = factor * (f0 * E + (1 - f0) * B)
        exact = through(f0, exact_avg[:, None], 1 - E, B)
        weight = (1 - f0) * passed[:, :, None] * passed[:, None] / passed_avg[:, None, None]
        exact_weight = (1 - f0) * exact[:, :, None] * exact[:, None] / (exact @ w)[:, None, None]
        print(
            f"f0 {f0}: furnace {total.min():.4f} to {total.max():.4f}, averaged over views "
            f"{(total @ w).min():.4f} to {(total @ w).max():.4f}; "
            f"scale up to {factor.max():.3f}, error {factor_error:.4f}; "
            f"scaled highlight {scaled.min():.4f} to {scaled.max():.4f}; "
            f"base weight up to {weight.max():.3f}, error {abs(weight - exact_weight).max():.4f}"
        )


def print_expected():
    """Print the values the shader tests compare with. They use no fitted formula."""
    mu, w = average_nodes()
    print("\nE and B:")
    for m, a in ((1.0, 0.25), (0.6, 0.25), (0.1, 0.25), (0.02, 0.01), (0.6, 0.64), (0.2, 0.64), (0.3, 0.09), (1.0, 0.64)):
        e, b, _ = integrals(m, a)
        print(f"  mu {m} width {a}: {e:.8f} {b:.8f}")

    print("average E, and of B:")
    average = {}
    for a, (e, b) in zip((0.01, 0.09, 0.25, 0.64, 1.0), zip(*(v @ w for v in table(mu, (0.01, 0.09, 0.25, 0.64, 1.0))))):
        average[a] = e, b
        print(f"  width {a}: {e:.8f} {b:.8f}")

    print("lobe, scale and base weight for f0 of 1, 0.5 and 0.04, at light cosine 0.6 and view cosine 0.2:")
    f0 = np.array([1, 0.5, 0.04])
    for a in (0.25, 0.64):
        (el, bl, _), (ev, bv, _), (eavg, bavg) = integrals(0.6, a), integrals(0.2, a), average[a]
        fresnel, back = share(f0, 1 - eavg)
        lobe = fresnel * back * (1 - el) * (1 - ev) / (np.pi * (1 - eavg))
        scale = 1 + back * (1 - ev) / ev
        passed = [through(f0, 1 - eavg, 1 - e, b) for e, b in ((el, bl), (ev, bv), (eavg, bavg))]
        base = (1 - f0) * passed[0] * passed[1] / passed[2]
        print(f"  width {a}: {lobe} {scale} {base}")


# Every bounce


def simulate(mu, a, f0, count=200_000):
    """Follow rays through a Smith GGX surface until they leave.

    Returns the light reflected for each `f0`. Heights are tracked by the fraction `c` of
    the surface below them. A ray with Smith's signed Lambda passes unobstructed from c to
    c' with probability (c / c')^Lambda, so an upward ray escapes with probability c^Lambda.
    """
    rng = np.random.default_rng(1)
    ray = np.tile([-np.sqrt(1 - mu * mu), 0, -mu], (count, 1))
    c, carried, total = np.ones(count), np.ones((len(f0), count)), np.zeros(len(f0))
    while len(c):
        # Leave the surface, or move to the height of the next facet.
        z = np.where(ray[:, 2] == 0, 1e-30, ray[:, 2])
        smith = (np.sqrt(z * z + a * a * (1 - z * z)) / z - 1) / 2
        chance = 1 - rng.random(len(c))
        leaves = (z > 0) & (chance <= c ** np.maximum(smith, 0))
        total += carried[:, leaves].sum(1)
        c = np.clip(c[~leaves] * chance[~leaves] ** (-1 / smith[~leaves]), 1e-300, 1)
        view, carried = -ray[~leaves], carried[:, ~leaves]

        # Reflect about a facet visible from the ray.
        stretched = view * [a, a, 1]
        stretched /= np.linalg.norm(stretched, axis=1, keepdims=True)
        z = 1 - rng.random(len(c)) * (1 + stretched[:, 2])
        angle, ring = 2 * np.pi * rng.random(len(c)), np.sqrt(np.maximum(1 - z * z, 0))
        facet = (stretched + np.stack([ring * np.cos(angle), ring * np.sin(angle), z], 1)) * [a, a, 1]
        facet /= np.linalg.norm(facet, axis=1, keepdims=True)
        cosine = np.clip((view * facet).sum(1), 0, 1)
        ray = 2 * cosine[:, None] * facet - view
        ray /= np.linalg.norm(ray, axis=1, keepdims=True)
        carried = carried * (f0[:, None] + (1 - f0[:, None]) * (1 - cosine) ** 5)
    return total / count


def compare_with_simulation():
    """Print the light reflected with every bounce, and as the shader estimates it."""
    f0, (mu, w) = np.array([1, 0.95, 0.8, 0.65, 0.5, 0.35, 0.2, 0.04]), average_nodes()
    print("f0", f0)
    for group in ((0.01, 0.03, 0.05, 0.1), (0.25, 0.4, 0.6, 0.8, 1.0)):
        errors = []
        for a in group:
            lost_average = loss(mu, a) @ w
            for m in (0.02, 0.05, 0.15, 0.3, 0.6, 1.0):
                # One bounce, then with the added lobe, then with the scale.
                e, b, _ = integrals(m, a)
                single = f0 * e + (1 - f0) * b
                fresnel, back = share(f0, loss_average(a))
                added = fresnel * back * loss(m, a) * lost_average / loss_average(a)
                scaled = single * (1 + back * loss(m, a) / (1 - loss(m, a)))
                errors.append(np.stack([single, single + added, scaled]) - simulate(m, a, f0))
        for name, low, high in zip(("one bounce", "added lobe", "scaled"), np.min(errors, 0), np.max(errors, 0)):
            print(f"widths {group[0]} to {group[-1]}, {name}: from {low.round(3)} to {high.round(3)}")


# Fitting


def minimax(residual, start, valid):
    """Refine `start` towards the smallest maximum error by reweighting least squares."""
    from scipy.optimize import least_squares

    c, weight, best = start, np.ones_like(residual(start)), (np.inf, start)
    for _ in range(25):
        c = least_squares(lambda c: weight * residual(c), c, x_scale="jac", max_nfev=20).x
        error = abs(residual(c))
        if error.max() < best[0] and valid(c):
            best = error.max(), c
        weight = weight * np.sqrt(0.2 + error / error.max())
        weight /= weight.mean()
    return best


def fit():
    x, _ = np.polynomial.legendre.leggauss(48)
    mu = np.concatenate((((x + 1) / 2) ** 2, [1.0, 1e-5]))
    widths = np.concatenate(([0.03125], np.linspace(0.05, 1, 39))) ** 2
    E, B = table(mu, widths)
    A, M = np.meshgrid(widths, mu, indexing="ij")

    # Fit 1 - E, starting from the coefficients in use.
    residual = lambda c: (loss(M, A, c) - (1 - E)).ravel()
    error, c = minimax(residual, np.array(LOSS), lambda c: (terms(LOSS_TERMS[1], M, A) @ c[3:]).min() > 0)
    print(f"LOSS {error:.4f}", np.array2string(c, precision=5))

    # Fit B / E through the cosine whose Schlick weight equals it.
    residual = lambda c: (schlick_weight(M, A, c) - B / E).ravel()
    error, c = minimax(residual, np.array(SCHLICK), lambda c: (1 + terms(SCHLICK_TERMS[1], M, A) @ c[7:]).min() > 0)
    print(f"SCHLICK {error:.4f}", np.array2string(c, precision=5))

    # Fit the averages of the formulas above, so that the light added is the light
    # they say is lost. An error matters in proportion to the largest loss at the width.
    nodes, w = average_nodes()
    widths = np.concatenate((2.0 ** np.linspace(-20, -9, 45), np.linspace(0.045, 1, 90) ** 2))
    lost = np.stack([loss(nodes, a) for a in widths])
    kept = (1 - lost) * np.stack([schlick_weight(nodes, a) for a in widths])
    residual = lambda c: (loss_average(widths, c) / (lost @ w) - 1) * lost.max(1)
    error, c = minimax(residual, np.array(LOSS_AVERAGE), lambda c: loss_average(widths, c).min() > 0)
    print(f"LOSS_AVERAGE {error:.4f}", np.array2string(c, precision=5))
    residual = lambda c: schlick_average(widths, c) - kept @ w
    error, c = minimax(residual, np.array(SCHLICK_AVERAGE), lambda c: schlick_average(widths, c).min() > 0)
    print(f"SCHLICK_AVERAGE {error:.4f}", np.array2string(c, precision=5))


if __name__ == "__main__":
    np.seterr(all="ignore")
    if sys.argv[1:] == ["fit"]:
        fit()
    elif sys.argv[1:] == ["simulate"]:
        compare_with_simulation()
    else:
        check_integrals()
        measure()
        print_expected()
