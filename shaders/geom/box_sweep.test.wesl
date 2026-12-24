// Generated from src/shaders/geom/box_sweep.test.wesl.j2. Do not edit.
// Check `box_sweep` and `box_sweep_bounds`.
//
// The expected values are worked out without the shader's method, which divides
// gaps by speeds. They come from three places: literals worked out by hand,
// tables of exact rationals from `misc/tools/references/geom/box_sweep.py`, and
// a brute-force search in integers.

import nibe_gpu::geom::box::{
    BoxSweepHit_2d,
    Box_2d_f32,
    box_empty_2d_f32,
    box_overlaps_2d_f32,
    box_sweep_2d,
    box_sweep_bounds_2d
};

import nibe_gpu::geom::box::{
    BoxSweepHit_3d,
    Box_3d_f32,
    box_empty_3d_f32,
    box_overlaps_3d_f32,
    box_sweep_3d,
    box_sweep_bounds_3d
};

import nibe_gpu::hash::integer::lowbias32;

// Each row: the moving box, its motion, the still box, the earliest and latest
// `t` allowed, the possible sides, and whether it hits.

// Each row: a box, its motion, and the tightest `f32` bounds of its exact path.

// Each row: the moving box, its motion, the still box, the earliest and latest
// `t` allowed, the possible sides, and whether it hits.

// Each row: a box, its motion, and the tightest `f32` bounds of its exact path.

// Returns whether `normal` names one of `sides`: it has a single component,
// equal to that of `sides`, or is zero when `sides` is.
fn is_one_side_2d(normal: vec2f, sides: vec2f) -> bool {
    let length = dot(abs(normal), vec2f(1.0));
    let wanted = min(dot(abs(sides), vec2f(1.0)), 1.0);
    return length == wanted && all((normal == vec2f(0.0)) | (normal == sides));
}

// Returns whether `sweep` is a hit within 2^-19 before `t`, on one of `sides`.
fn hits_2d(sweep: BoxSweepHit_2d, t: f32, sides: vec2f) -> bool {
    let in_time = sweep.t <= t && sweep.t >= t * 0.9999980926513671875;
    return sweep.hit && in_time && is_one_side_2d(sweep.normal, sides);
}

// Returns whether `sweep` is the documented miss.
fn misses_2d(sweep: BoxSweepHit_2d) -> bool {
    return !sweep.hit && sweep.t == 1.0 && all(sweep.normal == vec2f(0.0));
}

// Compares with exact first contact times. The window for `t` runs from the
// exact time less 2^-19 of itself up to the exact time, so a late `t` fails.
// On every exact hit, the box from `box_sweep_bounds` must reach the still box.
// Returns the number of failing rows and the last one.
@expects(vec2u(0u))
fn test_box_sweep_2d_matches_exact_times() -> vec2u {
    var moving_low = array<vec2f, 32>(
            vec2f(-2.49276854e-05, -8.48037871e-06),
            vec2f(-893119.812, 1870760.88),
            vec2f(3.2620008, -0.611112237),
            vec2f(5717.35059, -10425.3525),
            vec2f(-693.89386, 520.200317),
            vec2f(1637.17358, -159.694168),
            vec2f(-972501.75, 1725443.75),
            vec2f(-0.000693346607, -0.00833760947),
            vec2f(-3.04222704e-05, 1.11373711e-05),
            vec2f(0.000925614557, -0.000213683481),
            vec2f(-413.537842, 16.8973942),
            vec2f(-4.00363242e-05, 7.80577393e-05),
            vec2f(-1.64210833e-05, 0.000145480386),
            vec2f(1.55571774e-06, 3.8416315e-06),
            vec2f(-3.43733918e-05, 0.00383424736),
            vec2f(7.21308561e-06, 7.30150475e-07),
            vec2f(-49.0024376, 12.5439138),
            vec2f(0.205855027, 0.03517114),
            vec2f(1240.02185, 929.010315),
            vec2f(-200766.891, 163143.781),
            vec2f(-6954.94531, -1.0),
            vec2f(-1.0, -4700.20605),
            vec2f(-905.036133, -1.0),
            vec2f(-1.0, -786.304688),
            vec2f(-3554.39648, -1.0),
            vec2f(-1.0, -3114.41699),
            vec2f(-1428.56641, -1.0),
            vec2f(-1.0, -6087.36328),
            vec2f(-5660.85547, -1.0),
            vec2f(0.0, -1.0),
            vec2f(0.0, -1.0),
            vec2f(0.0, -1.0),
        );
    var moving_high = array<vec2f, 32>(
            vec2f(-2.17137349e-05, 4.00915269e-06),
            vec2f(1193711.25, 3867093.75),
            vec2f(5.04172325, -0.198584229),
            vec2f(13081.082, -3815.0481),
            vec2f(-320.444458, 770.228516),
            vec2f(2240.63696, 786.803284),
            vec2f(-611702.5, 2731545.75),
            vec2f(0.0102444692, 0.00553686032),
            vec2f(-1.08008153e-05, 3.58626239e-05),
            vec2f(0.0012786336, 0.000221325696),
            vec2f(-226.761124, 92.2631531),
            vec2f(-9.99748681e-06, 0.000130872213),
            vec2f(6.11221913e-05, 0.000224222749),
            vec2f(2.51596543e-06, 5.45105013e-06),
            vec2f(0.00164545805, 0.00420211907),
            vec2f(9.46556338e-06, 3.40828456e-06),
            vec2f(-28.4259472, 27.9643726),
            vec2f(0.260189503, 0.118233815),
            vec2f(1352.10461, 1969.51562),
            vec2f(-150233.344, 199654.891),
            vec2f(1237.05469, 1.0),
            vec2f(1.0, 3491.79395),
            vec2f(7286.96387, 1.0),
            vec2f(1.0, 7405.69531),
            vec2f(4637.60352, 1.0),
            vec2f(1.0, 5077.58301),
            vec2f(6763.43359, 1.0),
            vec2f(1.0, 2104.63672),
            vec2f(2531.14453, 1.0),
            vec2f(0.0, 1.0),
            vec2f(0.0, 1.0),
            vec2f(0.0, 1.0),
        );
    var motion = array<vec2f, 32>(
            vec2f(4.31926746e-05, -3.0324305e-05),
            vec2f(741167.875, -925193.188),
            vec2f(-5.16101694, -4.31035709),
            vec2f(15361.749, 26646.5215),
            vec2f(124.337013, -40.902977),
            vec2f(1833.14807, -109.702721),
            vec2f(1729779.62, 35641.6602),
            vec2f(0.0355349816, -0.0198176354),
            vec2f(5.11470462e-05, -5.94215599e-05),
            vec2f(-0.00066634902, -0.00127917761),
            vec2f(808.748352, -79.9929047),
            vec2f(-1.22818556e-05, -0.000212587416),
            vec2f(-0.000159432602, 0.00014414663),
            vec2f(-1.40654456e-05, -1.10443634e-05),
            vec2f(-0.00388573669, -0.00488806376),
            vec2f(-7.71705072e-06, 6.47357456e-06),
            vec2f(118.578522, 119.672867),
            vec2f(0.283578068, 0.396283418),
            vec2f(6660.90283, -4856.69727),
            vec2f(-80652.9766, -478711.688),
            vec2f(854.703125, 0.5),
            vec2f(0.5, 3797.20898),
            vec2f(-3458.04199, 0.5),
            vec2f(0.5, -269.051758),
            vec2f(-14.8154297, 0.5),
            vec2f(0.5, -2569.84961),
            vec2f(-2198.52051, 0.5),
            vec2f(0.5, 1907.23047),
            vec2f(3410.58789, 0.5),
            vec2f(1.1529215e+18, 0.0),
            vec2f(8.67361738e-19, 0.0),
            vec2f(1.1529215e+18, 0.0),
        );
    var still_low = array<vec2f, 32>(
            vec2f(-2.63471557e-05, -4.25047801e-05),
            vec2f(-2916206.25, -5839423.5),
            vec2f(-3.8793602, -3.91693497),
            vec2f(12921.3477, 14241.6758),
            vec2f(1305.08411, 2.58374429),
            vec2f(-1709.19312, -1077.24451),
            vec2f(111659.227, 952617.0),
            vec2f(-0.0460854545, 0.0295368265),
            vec2f(-1.40960228e-05, 4.79552182e-06),
            vec2f(-0.000624057662, -0.00100775936),
            vec2f(312.163147, -147.205032),
            vec2f(-0.000132019937, -0.000171982523),
            vec2f(-7.77560927e-05, 0.0003185799),
            vec2f(-1.09059056e-05, -5.43569695e-06),
            vec2f(-0.00409048889, -0.00102904241),
            vec2f(-3.0889737e-06, 7.94356583e-06),
            vec2f(-21.0119934, 22.328125),
            vec2f(0.127728567, 0.125558197),
            vec2f(2960.05713, -2118.56714),
            vec2f(-261605.109, -290375.312),
            vec2f(2091.75781, -3.0),
            vec2f(-3.0, 7289.00293),
            vec2f(-12555.0781, -3.0),
            vec2f(-3.0, -9247.35645),
            vec2f(-11761.2119, -3.0),
            vec2f(-3.0, -13876.2666),
            vec2f(-11819.0869, -3.0),
            vec2f(-3.0, 4011.86719),
            vec2f(5941.73242, -3.0),
            vec2f(8.67361738e-19, -1.0),
            vec2f(8.67361738e-19, -1.0),
            vec2f(1.1529215e+18, -1.0),
        );
    var still_high = array<vec2f, 32>(
            vec2f(-5.313982e-06, -1.19955694e-05),
            vec2f(-2699114.5, -3833407.25),
            vec2f(-1.78971004, -2.41413856),
            vec2f(18982.4824, 30321.7871),
            vec2f(2160.87817, 381.541656),
            vec2f(-261.08847, -694.436584),
            vec2f(1366272.25, 1642681.12),
            vec2f(-0.0149247712, 0.0335525461),
            vec2f(-1.22830243e-05, 8.43394537e-06),
            vec2f(0.000339828228, -6.08479058e-05),
            vec2f(821.733582, 256.376587),
            vec2f(-4.61607233e-05, -0.000104404317),
            vec2f(5.31972801e-05, 0.000510577986),
            vec2f(-5.34580613e-06, -1.23046857e-06),
            vec2f(-0.00159263611, 0.00280428724),
            vec2f(5.36369839e-07, 1.30690787e-05),
            vec2f(28.3691387, 67.365593),
            vec2f(0.231681228, 0.141624928),
            vec2f(4396.23096, 1102.71863),
            vec2f(-68914.1406, -43521.9414),
            vec2f(10283.7578, 3.0),
            vec2f(3.0, 15481.0029),
            vec2f(-4363.07812, 3.0),
            vec2f(3.0, -1055.35645),
            vec2f(-3569.21191, 3.0),
            vec2f(3.0, -5684.2666),
            vec2f(-3627.08691, 3.0),
            vec2f(3.0, 12203.8672),
            vec2f(14133.7324, 3.0),
            vec2f(1.1529215e+18, 1.0),
            vec2f(1.1529215e+18, 1.0),
            vec2f(1.1529215e+18, 1.0),
        );
    var window = array<vec2f, 32>(
            vec2f(0.115919694, 0.115919903),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(0.677637815, 0.677639008),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(0.0454956181, 0.0454957038),
            vec2f(0.879096687, 0.879098356),
            vec2f(0.666367054, 0.666368306),
            vec2f(0.858290315, 0.858291864),
            vec2f(0.654590249, 0.654591382),
            vec2f(0.490671337, 0.490672231),
            vec2f(0.401020437, 0.401021153),
            vec2f(0.865188479, 0.865190029),
            vec2f(0.0625234619, 0.0625235736),
            vec2f(0.0184826534, 0.018482687),
            vec2f(0.241401136, 0.241401583),
            vec2f(0.431711495, 0.43171227),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(7.5231495e-37, 7.52316385e-37),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
        );
    var sides = array<vec2f, 32>(
            vec2f(0.0, 1.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, -1.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, 1.0),
            vec2f(1.0, 0.0),
            vec2f(-1.0, 0.0),
            vec2f(0.0, 1.0),
            vec2f(0.0, -1.0),
            vec2f(1.0, 0.0),
            vec2f(1.0, 0.0),
            vec2f(1.0, 0.0),
            vec2f(-1.0, 0.0),
            vec2f(0.0, -1.0),
            vec2f(-1.0, 0.0),
            vec2f(0.0, 1.0),
            vec2f(-1.0, 0.0),
            vec2f(0.0, -1.0),
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
            vec2f(1.0, 0.0),
            vec2f(0.0, -1.0),
            vec2f(-1.0, 0.0),
            vec2f(-1.0, 0.0),
            vec2f(-1.0, 0.0),
            vec2f(-1.0, 0.0),
        );
    var hit = array<bool, 32>(
            true,
            false,
            false,
            true,
            false,
            false,
            false,
            false,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
        );

    var failures = vec2u(0u);
    for(var row = 0u; row < 32u; row++) {
        let moving = Box_2d_f32(moving_low[row], moving_high[row]);
        let still = Box_2d_f32(still_low[row], still_high[row]);
        let sweep = box_sweep_2d(moving, motion[row], still);
        let in_time = window[row].x <= sweep.t && sweep.t <= window[row].y;
        let found = !hit[row]
            || box_overlaps_2d_f32(box_sweep_bounds_2d(moving, motion[row]), still);
        if sweep.hit != hit[row] || !in_time || !found
            || !is_one_side_2d(sweep.normal, sides[row]) {
            failures = vec2u(failures.x + 1u, row);
        }
    }
    return failures;
}

// Compares with the tightest `f32` box around the exact path. Each side may lie
// one more `f32` beyond it, but never inside it. A side that the motion doesn't
// move outward must keep its value. Returns the number of failing rows and the
// last one.
@expects(vec2u(0u))
fn test_box_sweep_bounds_2d_matches_exact_path() -> vec2u {
    var box_low = array<vec2f, 18>(
            vec2f(-0.0031070488, 0.532972097),
            vec2f(0.0079117706, 54.7167053),
            vec2f(-0.000507689838, 0.00733103324),
            vec2f(-11.4749737, -0.407577068),
            vec2f(-0.00308497553, 0.0141800791),
            vec2f(0.291974664, 24.6819286),
            vec2f(-0.000308344461, -0.0365345329),
            vec2f(-0.547719479, 3.0359633),
            vec2f(21.2724075, 3.96801515e-05),
            vec2f(14.4212437, -8.3099636e-05),
            vec2f(-61.6837578, -0.480177432),
            vec2f(826.673645, -6.26033725e-05),
            vec2f(0.00489258394, 58.3214531),
            vec2f(0.00179160258, -287.129852),
            vec2f(0.000487895129, 0.000517836306),
            vec2f(48.7621078, 20.0196857),
            vec2f(1.0, 1.0),
            vec2f(-2.0, -2.0),
        );
    var box_high = array<vec2f, 18>(
            vec2f(0.343286663, 19.387104),
            vec2f(0.00836101826, 68.9939423),
            vec2f(6.93315554, 14.2322569),
            vec2f(-11.4537449, 28.3379574),
            vec2f(0.0109168272, 0.0321190432),
            vec2f(0.700749874, 24.7306671),
            vec2f(3.89597154, 4.19194317),
            vec2f(137.357147, 3.03693962),
            vec2f(21.2728825, 249.829712),
            vec2f(14.4212627, 2952.10498),
            vec2f(-61.682003, 197.712173),
            vec2f(826.674744, 0.00742505491),
            vec2f(0.0111450553, 346.587402),
            vec2f(0.0047107432, -287.129761),
            vec2f(15.9288445, 84.1621475),
            vec2f(72.6412964, 49.8316841),
            vec2f(2.0, 2.0),
            vec2f(-1.0, -1.0),
        );
    var motion = array<vec2f, 18>(
            vec2f(-0.15674676, 0.0373664275),
            vec2f(1.31420553, 0.00217125821),
            vec2f(-0.00171978015, 0.09143278),
            vec2f(-29.2751045, -0.937346697),
            vec2f(0.0, 13.1329088),
            vec2f(1797.02222, 0.0),
            vec2f(0.000371488743, 0.000107228894),
            vec2f(0.00245660287, 0.000256930973),
            vec2f(4.22530556, -24.3754692),
            vec2f(0.0, -0.000229256286),
            vec2f(0.0, -0.00552597642),
            vec2f(-463.697021, -0.00411826232),
            vec2f(-213.259125, -0.00230224896),
            vec2f(-53.1825218, 0.0),
            vec2f(0.0166280996, 118.679169),
            vec2f(0.0, -9.86144829),
            vec2f(-1.0, -1.0),
            vec2f(1.0, 1.0),
        );
    var exact_low = array<vec2f, 18>(
            vec2f(-0.159853816, 0.532972097),
            vec2f(0.0079117706, 54.7167053),
            vec2f(-0.00222747005, 0.00733103324),
            vec2f(-40.7500801, -1.34492385),
            vec2f(-0.00308497553, 0.0141800791),
            vec2f(0.291974664, 24.6819286),
            vec2f(-0.000308344461, -0.0365345329),
            vec2f(-0.547719479, 3.0359633),
            vec2f(21.2724075, -24.3754311),
            vec2f(14.4212437, -0.000312355929),
            vec2f(-61.6837578, -0.485703409),
            vec2f(362.976624, -0.00418086583),
            vec2f(-213.254242, 58.319149),
            vec2f(-53.1807327, -287.129852),
            vec2f(0.000487895129, 0.000517836306),
            vec2f(48.7621078, 10.1582375),
            vec2f(0.0, 0.0),
            vec2f(-2.0, -2.0),
        );
    var exact_high = array<vec2f, 18>(
            vec2f(0.343286663, 19.4244709),
            vec2f(1.32256663, 68.9961166),
            vec2f(6.93315554, 14.3236904),
            vec2f(-11.4537449, 28.3379574),
            vec2f(0.0109168272, 13.1650286),
            vec2f(1797.72302, 24.7306671),
            vec2f(3.89634323, 4.19205046),
            vec2f(137.359604, 3.03719664),
            vec2f(25.498188, 249.829712),
            vec2f(14.4212627, 2952.10498),
            vec2f(-61.682003, 197.712173),
            vec2f(826.674744, 0.00742505491),
            vec2f(0.0111450553, 346.587402),
            vec2f(0.0047107432, -287.129761),
            vec2f(15.9454727, 202.841324),
            vec2f(72.6412964, 49.8316841),
            vec2f(2.0, 2.0),
            vec2f(0.0, 0.0),
        );

    // The gap to the next `f32` is at most 2^-23 of the value. From exactly
    // zero, the next normal value is 2^-126 away.
    let spare = 1.1920928955078125e-07;
    let from_zero = vec2f(1.1754943508222875e-38);
    var failures = vec2u(0u);
    for(var row = 0u; row < 18u; row++) {
        let path = box_sweep_bounds_2d(Box_2d_f32(box_low[row], box_high[row]), motion[row]);
        let below = exact_low[row] - path.low;
        let above = path.high - exact_high[row];
        let contains = all(below >= vec2f(0.0)) && all(above >= vec2f(0.0));
        let spare_low = select(
                abs(exact_low[row]) * spare,
                from_zero,
                exact_low[row] == vec2f(0.0),
            );
        let spare_high = select(
                abs(exact_high[row]) * spare,
                from_zero,
                exact_high[row] == vec2f(0.0),
            );
        let tight = all(below <= spare_low) && all(above <= spare_high);
        let fixed_low = all((motion[row] < vec2f(0.0)) | (path.low == box_low[row]));
        let fixed_high = all((motion[row] > vec2f(0.0)) | (path.high == box_high[row]));
        if !contains || !tight || !fixed_low || !fixed_high {
            failures = vec2u(failures.x + 1u, row);
        }
    }
    return failures;
}

// Returns on which side of the still box the moving one lies along each axis
// after `time` 24ths of the motion: -1 below, 1 above, 0 level with it. All
// arithmetic is on small integers.
fn sides_at_2d(
    a_low: vec2i,
    a_high: vec2i,
    motion: vec2i,
    b_low: vec2i,
    b_high: vec2i,
    time: i32,
) -> vec2i {
    let below = 24i * a_high + time * motion < 24i * b_low;
    let above = 24i * a_low + time * motion > 24i * b_high;
    return select(select(vec2i(0i), vec2i(1i), above), -vec2i(1i), below);
}

// Compares with a search over time on small integer boxes. Speeds are at most 4,
// so contact begins at a multiple of 1/12, and testing each of those finds the
// exact first one. Halfway back to the previous multiple, the axes still apart
// show which sides may be reported.
//
// Small integers make ties, grazes, contact at both ends, sliding, zero motion
// and empty boxes common.
//
// The first component counts the cases where the library was wrong. The second
// checks only this test's own generator: it counts the kinds of case that came
// up too rarely to be covered, and no library bug can change it.
@expects(vec2u(0u))
fn test_box_sweep_2d_matches_integer_search() -> vec2u {
    var failures = 0u;
    var hits = 0u;
    var misses = 0u;
    var ties = 0u;
    var at_end = 0u;
    var pressed = 0u;
    var unpressed = 0u;
    var empties = 0u;
    for(var n = 0u; n < 6000u; n++) {
        // Pick low corners from -4 to 3 and speeds from -4 to 4. Sizes run from
        // 0 to 4 for the moving box and 0 to 3 for the still one. Every 16th
        // moving box is one smaller, so it can be empty.
        var a_low: vec2i;
        var a_high: vec2i;
        var b_low: vec2i;
        var b_high: vec2i;
        var motion: vec2i;
        for(var axis = 0u; axis < 2u; axis++) {
            let random = lowbias32(n * 4u + axis + 1u);
            a_low[axis] = i32(random & 7u) - 4i;
            b_low[axis] = i32((random >> 3u) & 7u) - 4i;
            a_high[axis] = a_low[axis] + i32((random >> 6u) & 31u) % 5i
                - select(0i, 1i, n % 16u == 0u);
            b_high[axis] = b_low[axis] + i32((random >> 11u) & 31u) % 4i;
            motion[axis] = i32((random >> 16u) & 255u) % 9i - 4i;
        }
        let empty = any(a_low > a_high);

        // Search for the first multiple of 1/12 at which the boxes touch.
        var first = -1i;
        for(var k = 0i; k <= 12i && first < 0i; k++) {
            if !empty
                && all(sides_at_2d(a_low, a_high, motion, b_low, b_high, 2i * k) == vec2i(0i)) {
                first = k;
            }
        }
        let sides = vec2f(sides_at_2d(a_low, a_high, motion, b_low, b_high, 2i * first - 1i));

        // Swap the boxes too: that reverses the motion and the normal.
        let moving = Box_2d_f32(vec2f(a_low), vec2f(a_high));
        let still = Box_2d_f32(vec2f(b_low), vec2f(b_high));
        let forward = box_sweep_2d(moving, vec2f(motion), still);
        let swapped = box_sweep_2d(still, -vec2f(motion), moving);
        var matches: bool;
        if first < 0i {
            matches = misses_2d(forward) && misses_2d(swapped);
        } else {
            // Scaling by 12 makes the exact time an integer. Never late, and
            // early by the documented 2^-19 plus the rounding of that product.
            let early = f32(first) - vec2f(forward.t, swapped.t) * 12.0;
            let in_time = all(early >= vec2f(0.0)) && all(early <= vec2f(f32(first) * 2.2e-06));
            let sides_match = is_one_side_2d(forward.normal, sides)
                && is_one_side_2d(swapped.normal, -sides);
            let found = box_overlaps_2d_f32(box_sweep_bounds_2d(moving, vec2f(motion)), still);
            matches = forward.hit && swapped.hit && in_time && sides_match && found;
        }
        failures += u32(!matches);

        // Count how often each kind of case came up.
        let side_count = dot(abs(sides), vec2f(1.0));
        hits += u32(first > 0i);
        misses += u32(first < 0i && !empty);
        ties += u32(first > 0i && side_count > 1.0);
        at_end += u32(first == 12i);
        pressed += u32(first == 0i && side_count > 0.0);
        unpressed += u32(first == 0i && side_count == 0.0);
        empties += u32(empty);
    }

    // Generator check only: each kind needs a fair number of cases.
    var rare = u32(hits <= 100u) + u32(misses <= 100u) + u32(ties <= 10u) + u32(at_end <= 10u);
    rare += u32(pressed <= 10u) + u32(unpressed <= 100u) + u32(empties <= 100u);
    return vec2u(failures, rare);
}

// Presses a box onto a floor for 500 steps while it slides along x, following
// the documented recipe: keep the nearest hit with a nonzero normal, stop `gap`
// before it, then slide with the rest of the motion. The floor is a row of
// boxes, so the path crosses many seams. All sizes are multiples of `scale`.
//
// The box is stored as a centre, so its corners are rounded again at each step.
//
// Returns whether the box stayed above the floor, ended close to it, and slid
// the whole way without catching on a seam.
fn slides_on_floor_2d(origin: f32, scale: f32, gap: f32) -> vec3<bool> {
    let half_size = vec2f(0.3) * scale;
    let motion = vec2f(0.37, -0.61) * scale;
    let start = vec2f(origin) + vec2f(0.0, 5.0) * scale;
    var centre = start;
    var above = true;
    for(var frame = 0u; frame < 500u; frame++) {
        var remaining = motion;
        for(var leg = 0u; leg < 2u; leg++) {
            // Find the nearest floor box that blocks the motion.
            let moving = Box_2d_f32(centre - half_size, centre + half_size);
            var nearest = 1.0;
            var normal = vec2f(0.0);
            let below = floor((centre.x - origin) / (8.0 * scale));
            for(var offset = -1.0; offset <= 1.0; offset += 1.0) {
                let tile_x = origin + (below + offset) * 8.0 * scale;
                let tile = Box_2d_f32(
                        vec2f(tile_x, origin - scale),
                        vec2f(tile_x + 8.0 * scale, origin),
                    );
                let sweep = box_sweep_2d(moving, remaining, tile);
                if any(sweep.normal != vec2f(0.0)) && sweep.t < nearest {
                    nearest = sweep.t;
                    normal = sweep.normal;
                }
            }

            // Stop short of it, then keep only the motion along its surface.
            if any(normal != vec2f(0.0)) {
                nearest = max(nearest - gap / abs(dot(remaining, normal)), 0.0);
            }
            centre += remaining * nearest;
            let rest = remaining * (1.0 - nearest);
            remaining = rest - normal * dot(rest, normal);
        }
        above = above && centre.y - half_size.y > origin;
    }

    // The slide is 500 steps of 0.37. Allow 1% for rounding of the centre.
    let height = centre.y - half_size.y - origin;
    let slide = (centre.x - start.x) / scale;
    return vec3(above, height < 2.0 * gap, abs(slide - 185.0) < 1.85);
}

@expects(vec3<bool>(true))
fn test_box_sweep_2d_pressed_box_slides_on_floor() -> vec3<bool> {
    return slides_on_floor_2d(0.0, 1.0, 0.001);
}

// At 2^20, neighbouring `f32` values are 1/8 apart. The gap is eight times that.
@expects(vec3<bool>(true))
fn test_box_sweep_2d_pressed_box_slides_on_floor_at_large_coordinates() -> vec3<bool> {
    return slides_on_floor_2d(1048576.0, 64.0, 1.0);
}

// Paths that touch the still box at exactly one time, t = 1 - s, where one
// axis stops overlapping just as another starts. The moving box starts at s on
// one axis and m * s on the other and moves by (1, m), so all inputs are exact,
// but the two computed times usually differ and a direct comparison misses.
// Returns the number of paths missed, given the wrong side, or given a time
// too late or too early.
fn graze_failures_2d(mirror: vec2f) -> u32 {
    var failures = 0u;
    for(var m = 3.0; m <= 7.0; m += 2.0) {
        for(var k = 20; k <= 30; k++) {
            for(var a = 1.0; a <= 64.0; a += 1.0) {
                let s = ldexp(a, -k);

                let moving_low = vec2f(s, -1.0) * mirror;
                let moving_high = vec2f(2.0, m * s) * mirror;
                let still_low = vec2f(-1.0, m) * mirror;
                let still_high = vec2f(1.0, m + 7.0) * mirror;
                let motion = vec2f(1.0, m) * mirror;
                let moving = Box_2d_f32(min(moving_low, moving_high), max(moving_low, moving_high));
                let still = Box_2d_f32(min(still_low, still_high), max(still_low, still_high));
                let sweep = box_sweep_2d(moving, motion, still);

                // `1 - t` is exact here, so comparing it with `s` is too.
                let left = 1.0 - sweep.t;
                let in_time = left >= s && left <= s + 1.9073486328125e-06;
                let side_matches = all(sweep.normal == vec2f(0.0, -1.0) * mirror);
                failures += u32(!(sweep.hit && in_time && side_matches));
            }
        }
    }
    return failures;
}

@expects(vec4u(0u))
fn test_box_sweep_2d_exact_grazes_hit() -> vec4u {
    return vec4u(
            graze_failures_2d(vec2f(1.0, 1.0)),
            graze_failures_2d(vec2f(-1.0, 1.0)),
            graze_failures_2d(vec2f(1.0, -1.0)),
            graze_failures_2d(vec2f(-1.0, -1.0)),
        );
}

// Boxes one `f32` apart, or overlapping by one, must not be mistaken for each
// other: `t` is 0 only when the boxes share a point at the start.
@expects(vec4<bool>(true))
fn test_box_sweep_2d_start_is_exact() -> vec4<bool> {
    let still = Box_2d_f32(vec2f(1.0), vec2f(2.0));
    let apart = Box_2d_f32(vec2f(0.0), vec2f(0.99999994));
    let touching = Box_2d_f32(vec2f(0.0), vec2f(1.0));
    let inside = Box_2d_f32(vec2f(0.0), vec2f(1.0000001));
    let from_apart = box_sweep_2d(apart, vec2f(1.0), still);
    return vec4(
            from_apart.hit && from_apart.t > 0.0 && from_apart.t <= 5.9604644775390625e-08,
            misses_2d(box_sweep_2d(apart, vec2f(0.0), still)),
            hits_2d(box_sweep_2d(touching, vec2f(1.0), still), 0.0, vec2f(-1.0)),
            hits_2d(box_sweep_2d(inside, vec2f(1.0), still), 0.0, vec2f(0.0)),
        );
}

// The `box_empty` corners are the largest finite values, so a careless
// subtraction overflows. An empty box never hits and its path is itself.
@expects(vec4<bool>(true))
fn test_box_sweep_2d_box_empty() -> vec4<bool> {
    let empty = box_empty_2d_f32();
    let unit = Box_2d_f32(vec2f(0.0), vec2f(1.0));
    let path = box_sweep_bounds_2d(empty, vec2f(-3.0));
    return vec4(
            misses_2d(box_sweep_2d(empty, vec2f(1.0), unit)),
            misses_2d(box_sweep_2d(unit, vec2f(1.0), empty)),
            misses_2d(box_sweep_2d(empty, vec2f(0.0), empty)),
            all(path.low == empty.low) && all(path.high == empty.high),
        );
}

// Near 2^24 the exact path ends halfway between two `f32` values, and rounding
// to the nearest one would leave its last point outside.
@expects(vec4<bool>(true))
fn test_box_sweep_bounds_2d_covers_rounded_end() -> vec4<bool> {
    let box = Box_2d_f32(vec2f(-16777216.0), vec2f(16777216.0));
    let up = box_sweep_bounds_2d(box, vec2f(1.0));
    let down = box_sweep_bounds_2d(box, vec2f(-1.0));
    return vec4(
            all(up.high >= vec2f(16777218.0)) && all(up.high <= vec2f(16777220.0)),
            all(up.low == box.low),
            all(down.low <= vec2f(-16777218.0)) && all(down.low >= vec2f(-16777220.0)),
            all(down.high == box.high),
        );
}

// Returns whether `normal` names one of `sides`: it has a single component,
// equal to that of `sides`, or is zero when `sides` is.
fn is_one_side_3d(normal: vec3f, sides: vec3f) -> bool {
    let length = dot(abs(normal), vec3f(1.0));
    let wanted = min(dot(abs(sides), vec3f(1.0)), 1.0);
    return length == wanted && all((normal == vec3f(0.0)) | (normal == sides));
}

// Returns whether `sweep` is a hit within 2^-19 before `t`, on one of `sides`.
fn hits_3d(sweep: BoxSweepHit_3d, t: f32, sides: vec3f) -> bool {
    let in_time = sweep.t <= t && sweep.t >= t * 0.9999980926513671875;
    return sweep.hit && in_time && is_one_side_3d(sweep.normal, sides);
}

// Returns whether `sweep` is the documented miss.
fn misses_3d(sweep: BoxSweepHit_3d) -> bool {
    return !sweep.hit && sweep.t == 1.0 && all(sweep.normal == vec3f(0.0));
}

// Compares with exact first contact times. The window for `t` runs from the
// exact time less 2^-19 of itself up to the exact time, so a late `t` fails.
// On every exact hit, the box from `box_sweep_bounds` must reach the still box.
// Returns the number of failing rows and the last one.
@expects(vec2u(0u))
fn test_box_sweep_3d_matches_exact_times() -> vec2u {
    var moving_low = array<vec3f, 32>(
            vec3f(0.0231602285, -0.0923942998, 0.103986204),
            vec3f(0.0168575831, 0.0460056625, 0.0028976514),
            vec3f(-107.557472, 308.130585, -56.7080383),
            vec3f(-96913.7266, -280613.125, -171164.297),
            vec3f(-122114.586, -196904.312, -9436.43848),
            vec3f(-177257.422, 399408.156, 503983.125),
            vec3f(489.264465, 21.6343479, 49.5928001),
            vec3f(1.23171776e-05, 5.91142589e-06, 1.29350219e-05),
            vec3f(0.0470483378, 0.119411223, 0.108862281),
            vec3f(-0.518655658, -2.4251256, -3.77279639),
            vec3f(-13627.2188, -20465.3477, -5770.86182),
            vec3f(-35540.5977, 65187.3125, -46939.6211),
            vec3f(-0.000146187944, -0.00016144017, 0.000129826367),
            vec3f(-3.85934936e-06, -2.70053033e-06, -8.21080675e-07),
            vec3f(3.31170154, -4.88282871, 2.99223185),
            vec3f(24078.5195, 14704.8828, 517.102234),
            vec3f(-0.603927255, 0.389371842, 0.629745305),
            vec3f(0.18474932, 0.398811072, 0.364971519),
            vec3f(-1.64623975e-06, -2.89906984e-06, -3.47319826e-07),
            vec3f(1775108.88, 1383226.88, 597390.125),
            vec3f(-864.226562, -1.0, -1.0),
            vec3f(-1.0, -6697.24512, -1.0),
            vec3f(-1.0, -1.0, -5970.86816),
            vec3f(-5265.19434, -1.0, -1.0),
            vec3f(-1.0, -7324.53125, -1.0),
            vec3f(-1.0, -1.0, -7785.41992),
            vec3f(-6254.91309, -1.0, -1.0),
            vec3f(-1.0, -2663.78125, -1.0),
            vec3f(-1.0, -1.0, -4247.21094),
            vec3f(0.0, -1.0, -1.0),
            vec3f(0.0, -1.0, -1.0),
            vec3f(0.0, -1.0, -1.0),
        );
    var moving_high = array<vec3f, 32>(
            vec3f(0.0544321574, -0.054781206, 0.143068671),
            vec3f(0.0404259972, 0.0675006881, 0.00636108452),
            vec3f(132.777222, 534.670959, -20.2071495),
            vec3f(144244.141, -260368.438, -88405.0625),
            vec3f(-36023.8047, -130144.977, 39961.4766),
            vec3f(-38281.9492, 661180.812, 594209.562),
            vec3f(504.850922, 135.413498, 203.440338),
            vec3f(1.91968993e-05, 1.28136708e-05, 1.74982069e-05),
            vec3f(0.0586694404, 0.181039467, 0.118643746),
            vec3f(0.974470794, -1.72886062, -2.82835221),
            vec3f(17914.4551, -11773.3232, 13707.1875),
            vec3f(-25004.1191, 74580.8047, -18461.5449),
            vec3f(-0.000120500576, -4.19934404e-05, 0.000188738224),
            vec3f(-1.66884195e-06, -1.0124154e-06, 2.80198014e-06),
            vec3f(5.71030998, -2.84820771, 5.34483194),
            vec3f(33306.125, 17324.4336, 10650.7637),
            vec3f(-0.334676534, 0.667245209, 1.07917511),
            vec3f(0.376531541, 0.488960624, 0.444495022),
            vec3f(-1.22142421e-06, -2.44936905e-06, 6.25446788e-08),
            vec3f(1843219.62, 2197548.0, 1020924.56),
            vec3f(7327.77344, 1.0, 1.0),
            vec3f(1.0, 1494.75488, 1.0),
            vec3f(1.0, 1.0, 2221.13184),
            vec3f(2926.80566, 1.0, 1.0),
            vec3f(1.0, 867.46875, 1.0),
            vec3f(1.0, 1.0, 406.580078),
            vec3f(1937.08691, 1.0, 1.0),
            vec3f(1.0, 5528.21875, 1.0),
            vec3f(1.0, 1.0, 3944.78906),
            vec3f(0.0, 1.0, 1.0),
            vec3f(0.0, 1.0, 1.0),
            vec3f(0.0, 1.0, 1.0),
        );
    var motion = array<vec3f, 32>(
            vec3f(0.204409197, -0.0153838312, 0.02539232),
            vec3f(0.0645575598, 0.0227748957, -0.0496830866),
            vec3f(-745.535767, -579.610718, 953.303345),
            vec3f(221919.016, 410130.375, 416527.656),
            vec3f(-454440.25, 416385.5, -503185.031),
            vec3f(-887156.75, 209217.781, -982772.062),
            vec3f(-982.931702, 237.15419, 270.70575),
            vec3f(-2.97153019e-05, 1.4971818e-05, -2.00304203e-05),
            vec3f(-0.106248967, -0.145619869, 0.175376743),
            vec3f(-2.17623448, 3.53734112, 4.81591654),
            vec3f(-41226.125, 23075.7969, 21476.5977),
            vec3f(83516.7578, 20813.4434, -92016.2344),
            vec3f(0.000389240304, 0.00031222406, -0.000285971008),
            vec3f(-4.8638085e-06, -7.34248999e-07, 1.10517385e-05),
            vec3f(-6.23149014, -9.66977119, 13.1900291),
            vec3f(65530.8945, -38593.3867, 14474.4473),
            vec3f(-0.310983211, 0.184275553, -0.730356157),
            vec3f(0.730792403, -0.949268043, -0.22040242),
            vec3f(-2.18805667e-06, 6.25470466e-06, 1.76655419e-07),
            vec3f(-3048333.25, -1448465.75, 3753843.75),
            vec3f(-1111.14258, 0.5, 0.5),
            vec3f(0.5, 1190.19141, 0.5),
            vec3f(0.5, 0.5, 167.054688),
            vec3f(3231.31055, 0.5, 0.5),
            vec3f(0.5, 1881.87109, 0.5),
            vec3f(0.5, 0.5, 3338.40723),
            vec3f(913.952148, 0.5, 0.5),
            vec3f(0.5, -2839.29785, 0.5),
            vec3f(0.5, 0.5, 457.257812),
            vec3f(1.1529215e+18, 0.0, 0.0),
            vec3f(8.67361738e-19, 0.0, 0.0),
            vec3f(1.1529215e+18, 0.0, 0.0),
        );
    var still_low = array<vec3f, 32>(
            vec3f(-0.115595959, 0.0814305171, 0.0153652076),
            vec3f(-0.0879352987, 0.0685363561, -0.00510954577),
            vec3f(-98.0553741, 194.531769, -305.623749),
            vec3f(-273064.469, 65692.1484, 113176.375),
            vec3f(-57298.0508, -66691.5547, -299695.688),
            vec3f(-475972.469, -144803.938, 173749.766),
            vec3f(-675.716309, 195.595947, -51.8393402),
            vec3f(-9.16039698e-06, 7.45679199e-06, 1.14276747e-06),
            vec3f(0.00583747169, 0.00185312924, 0.152700111),
            vec3f(-3.44366837, -1.92928696, 1.0105871),
            vec3f(-26655.3457, 3551.79248, -36401.9258),
            vec3f(-14026.1357, 39714.1172, -86918.75),
            vec3f(0.000209208971, -6.23076776e-05, -0.000203497679),
            vec3f(-5.86868782e-06, -7.46206115e-06, 7.69669623e-06),
            vec3f(-3.19501567, -9.46054745, 11.4342585),
            vec3f(34470.75, 14753.9297, -14684.582),
            vec3f(-0.813478053, -0.150844604, 0.434084177),
            vec3f(0.506557882, -0.310101241, -0.00318414508),
            vec3f(-2.55375539e-06, -2.98554738e-07, -4.75872724e-07),
            vec3f(-1161527.75, -227909.75, 2527212.0),
            vec3f(-10167.3691, -3.0, -3.0),
            vec3f(-3.0, 2684.94629, -3.0),
            vec3f(-3.0, -3.0, 2388.18652),
            vec3f(6158.11621, -3.0, -3.0),
            vec3f(-3.0, 2749.33984, -3.0),
            vec3f(-3.0, -3.0, 3744.9873),
            vec3f(2851.03906, -3.0, -3.0),
            vec3f(-3.0, -13695.0791, -3.0),
            vec3f(-3.0, -3.0, 4402.04688),
            vec3f(8.67361738e-19, -1.0, -1.0),
            vec3f(8.67361738e-19, -1.0, -1.0),
            vec3f(1.1529215e+18, -1.0, -1.0),
        );
    var still_high = array<vec3f, 32>(
            vec3f(-0.0454846621, 0.132956296, 0.123427279),
            vec3f(-0.0425694659, 0.123651512, 0.0399702191),
            vec3f(167.960327, 399.956207, -117.649231),
            vec3f(-206755.719, 413884.094, 449848.719),
            vec3f(103884.789, 134528.516, -196578.812),
            vec3f(-383019.344, -110004.359, 630448.938),
            vec3f(-323.819031, 384.402374, 313.870239),
            vec3f(-2.62342974e-06, 2.18086971e-05, 1.06315956e-05),
            vec3f(0.0478303917, 0.112580068, 0.251152337),
            vec3f(-1.35667777, 1.78912663, 1.98752832),
            vec3f(29941.4727, 42550.8711, 11397.4785),
            vec3f(46457.8711, 95113.1016, -25746.8418),
            vec3f(0.000226274351, 0.000111184025, -6.38447164e-05),
            vec3f(-3.32772333e-06, -6.36550226e-07, 1.40028305e-05),
            vec3f(0.989148855, -3.98901677, 14.2799559),
            vec3f(42885.2695, 38981.4961, 15767.4727),
            vec3f(-0.438166022, 0.558613896, 0.610306501),
            vec3f(0.688478172, 0.0143471248, 0.413550735),
            vec3f(-2.26461975e-06, 2.80370955e-06, 1.50688345e-06),
            vec3f(345785.875, 584935.062, 3261432.5),
            vec3f(-1975.36914, 3.0, 3.0),
            vec3f(3.0, 10876.9463, 3.0),
            vec3f(3.0, 3.0, 10580.1865),
            vec3f(14350.1162, 3.0, 3.0),
            vec3f(3.0, 10941.3398, 3.0),
            vec3f(3.0, 3.0, 11936.9873),
            vec3f(11043.0391, 3.0, 3.0),
            vec3f(3.0, -5503.0791, 3.0),
            vec3f(3.0, 3.0, 12594.0469),
            vec3f(1.1529215e+18, 1.0, 1.0),
            vec3f(1.1529215e+18, 1.0, 1.0),
            vec3f(1.1529215e+18, 1.0, 1.0),
        );
    var window = array<vec2f, 32>(
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(1.0, 1.0),
            vec2f(0.82720089, 0.82720238),
            vec2f(0.502790749, 0.502791703),
            vec2f(0.194189385, 0.194189742),
            vec2f(0.79713428, 0.797135711),
            vec2f(0.664119542, 0.664120734),
            vec2f(0.131446227, 0.131446466),
            vec2f(0.847057521, 0.847059071),
            vec2f(0.442890227, 0.442891032),
            vec2f(0.461668044, 0.461668909),
            vec2f(0.0177721195, 0.0177721512),
            vec2f(0.0266154632, 0.0266155116),
            vec2f(0.405010194, 0.405010939),
            vec2f(0.343870789, 0.343871415),
            vec2f(0.551128209, 0.551129222),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
            vec2f(7.5231495e-37, 7.52316385e-37),
            vec2f(0.999998093, 1.0),
            vec2f(0.999998093, 1.0),
        );
    var sides = array<vec3f, 32>(
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(0.0, -1.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, -1.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, -1.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, -1.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
        );
    var hit = array<bool, 32>(
            false,
            false,
            false,
            false,
            false,
            false,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
            true,
        );

    var failures = vec2u(0u);
    for(var row = 0u; row < 32u; row++) {
        let moving = Box_3d_f32(moving_low[row], moving_high[row]);
        let still = Box_3d_f32(still_low[row], still_high[row]);
        let sweep = box_sweep_3d(moving, motion[row], still);
        let in_time = window[row].x <= sweep.t && sweep.t <= window[row].y;
        let found = !hit[row]
            || box_overlaps_3d_f32(box_sweep_bounds_3d(moving, motion[row]), still);
        if sweep.hit != hit[row] || !in_time || !found
            || !is_one_side_3d(sweep.normal, sides[row]) {
            failures = vec2u(failures.x + 1u, row);
        }
    }
    return failures;
}

// Compares with the tightest `f32` box around the exact path. Each side may lie
// one more `f32` beyond it, but never inside it. A side that the motion doesn't
// move outward must keep its value. Returns the number of failing rows and the
// last one.
@expects(vec2u(0u))
fn test_box_sweep_bounds_3d_matches_exact_path() -> vec2u {
    var box_low = array<vec3f, 18>(
            vec3f(-1934.29614, -0.000167220816, 0.000391848356),
            vec3f(-0.00016816982, -8.45836694e-05, -0.000625490851),
            vec3f(0.0502852611, -3.93524933, 3522.38354),
            vec3f(0.00118729123, 365.641449, -133.403458),
            vec3f(-7.70047245e-06, -0.404606819, -0.000680725905),
            vec3f(-108.584267, 0.00119916967, 30.456377),
            vec3f(0.025400497, 0.0036267885, -0.0124806054),
            vec3f(-1562.16992, 1.20585656, -3830.02197),
            vec3f(5.95632458, 0.517850101, -0.858191907),
            vec3f(53.7564621, 0.0157078989, 0.874252617),
            vec3f(0.00277050631, -0.870008647, 0.273963809),
            vec3f(0.000588015537, -330.220703, -53.3693085),
            vec3f(-0.036738351, -0.0526316911, -0.462987602),
            vec3f(0.00616002409, 1270.54443, -11.9720573),
            vec3f(3.72072792, -0.0044194581, -1.97085655),
            vec3f(-0.114973977, -5.17823458, 0.000411741465),
            vec3f(1.0, 1.0, 1.0),
            vec3f(-2.0, -2.0, -2.0),
        );
    var box_high = array<vec3f, 18>(
            vec3f(-1934.28833, -6.03932494e-05, 0.00915629044),
            vec3f(0.0029704289, 394.644684, 0.0152343418),
            vec3f(842.133972, 1023.63409, 3523.96777),
            vec3f(0.012614239, 365.649872, -133.391006),
            vec3f(0.362916559, -0.206585303, 0.00442458456),
            vec3f(-95.4375, 870.274414, 30.4570847),
            vec3f(87.875061, 0.0124993473, 21.7780609),
            vec3f(-1562.16589, 259.528687, -3812.85767),
            vec3f(5.95680952, 395.861206, -0.858053982),
            vec3f(53.7678032, 0.0161762014, 0.875736535),
            vec3f(0.267895937, -0.866665602, 0.274207503),
            vec3f(1.31608927, -319.711365, -53.3586731),
            vec3f(-0.0299977176, 4.67073965, -0.462153256),
            vec3f(532.04071, 1270.54456, -11.9717283),
            vec3f(647.010986, 2.98617196, -1.02498698),
            vec3f(-0.114837937, 9.91999817, 0.485220999),
            vec3f(2.0, 2.0, 2.0),
            vec3f(-1.0, -1.0, -1.0),
        );
    var motion = array<vec3f, 18>(
            vec3f(0.0, -0.00138679438, -0.000435002963),
            vec3f(1.81847632, -1.52622497, 13.7890263),
            vec3f(-0.000639007194, 0.000439162599, 2.30414486),
            vec3f(-0.238721117, -0.00227151578, -3.41075101e-05),
            vec3f(0.00058116368, 0.400981486, -4.17362547),
            vec3f(0.507579744, -0.0856127292, 390.338257),
            vec3f(-0.0202494375, 0.110335812, 1.52232838),
            vec3f(2.37128592, 0.0337569788, -0.00424160063),
            vec3f(0.0796144232, 0.00395652931, 10.3324785),
            vec3f(-309.394806, -0.0420947485, 3.29435635),
            vec3f(0.0, 1.68896949, 0.52885884),
            vec3f(-14.1572104, -0.0183300078, 0.000196656503),
            vec3f(0.000830220524, 0.0, 122.903099),
            vec3f(-0.0138851609, -0.0490618832, -489.272125),
            vec3f(-550.545166, -26.4024658, 0.0),
            vec3f(-684.125854, 0.961438596, 0.153040439),
            vec3f(-1.0, -1.0, -1.0),
            vec3f(1.0, 1.0, 1.0),
        );
    var exact_low = array<vec3f, 18>(
            vec3f(-1934.29614, -0.00155401521, -4.31546068e-05),
            vec3f(-0.00016816982, -1.52630961, -0.000625490851),
            vec3f(0.0496462509, -3.93524933, 3522.38354),
            vec3f(-0.237533838, 365.63916, -133.403503),
            vec3f(-7.70047245e-06, -0.404606819, -4.17430639),
            vec3f(-108.584267, -0.0844135657, 30.456377),
            vec3f(0.00515105948, 0.0036267885, -0.0124806054),
            vec3f(-1562.16992, 1.20585656, -3830.02637),
            vec3f(5.95632458, 0.517850101, -0.858191907),
            vec3f(-255.638351, -0.0263868496, 0.874252617),
            vec3f(0.00277050631, -0.870008647, 0.273963809),
            vec3f(-14.1566229, -330.239044, -53.3693085),
            vec3f(-0.036738351, -0.0526316911, -0.462987602),
            vec3f(-0.00772513682, 1270.49536, -501.244202),
            vec3f(-546.824463, -26.4068871, -1.97085655),
            vec3f(-684.240845, -5.17823458, 0.000411741465),
            vec3f(0.0, 0.0, 0.0),
            vec3f(-2.0, -2.0, -2.0),
        );
    var exact_high = array<vec3f, 18>(
            vec3f(-1934.28833, -6.03932494e-05, 0.00915629044),
            vec3f(1.82144678, 394.644684, 13.8042612),
            vec3f(842.133972, 1023.63458, 3526.27197),
            vec3f(0.012614239, 365.649872, -133.391006),
            vec3f(0.363497734, 0.194396183, 0.00442458456),
            vec3f(-94.9299164, 870.274414, 420.795349),
            vec3f(87.875061, 0.122835159, 23.3003902),
            vec3f(-1559.79456, 259.562469, -3812.85767),
            vec3f(6.03642416, 395.865173, 9.47442532),
            vec3f(53.7678032, 0.0161762014, 4.17009306),
            vec3f(0.267895937, 0.822303891, 0.803066373),
            vec3f(1.31608927, -319.711365, -53.3584747),
            vec3f(-0.0291674957, 4.67073965, 122.440948),
            vec3f(532.04071, 1270.54456, -11.9717283),
            vec3f(647.010986, 2.98617196, -1.02498698),
            vec3f(-0.114837937, 10.8814373, 0.638261437),
            vec3f(2.0, 2.0, 2.0),
            vec3f(0.0, 0.0, 0.0),
        );

    // The gap to the next `f32` is at most 2^-23 of the value. From exactly
    // zero, the next normal value is 2^-126 away.
    let spare = 1.1920928955078125e-07;
    let from_zero = vec3f(1.1754943508222875e-38);
    var failures = vec2u(0u);
    for(var row = 0u; row < 18u; row++) {
        let path = box_sweep_bounds_3d(Box_3d_f32(box_low[row], box_high[row]), motion[row]);
        let below = exact_low[row] - path.low;
        let above = path.high - exact_high[row];
        let contains = all(below >= vec3f(0.0)) && all(above >= vec3f(0.0));
        let spare_low = select(
                abs(exact_low[row]) * spare,
                from_zero,
                exact_low[row] == vec3f(0.0),
            );
        let spare_high = select(
                abs(exact_high[row]) * spare,
                from_zero,
                exact_high[row] == vec3f(0.0),
            );
        let tight = all(below <= spare_low) && all(above <= spare_high);
        let fixed_low = all((motion[row] < vec3f(0.0)) | (path.low == box_low[row]));
        let fixed_high = all((motion[row] > vec3f(0.0)) | (path.high == box_high[row]));
        if !contains || !tight || !fixed_low || !fixed_high {
            failures = vec2u(failures.x + 1u, row);
        }
    }
    return failures;
}

// Returns on which side of the still box the moving one lies along each axis
// after `time` 24ths of the motion: -1 below, 1 above, 0 level with it. All
// arithmetic is on small integers.
fn sides_at_3d(
    a_low: vec3i,
    a_high: vec3i,
    motion: vec3i,
    b_low: vec3i,
    b_high: vec3i,
    time: i32,
) -> vec3i {
    let below = 24i * a_high + time * motion < 24i * b_low;
    let above = 24i * a_low + time * motion > 24i * b_high;
    return select(select(vec3i(0i), vec3i(1i), above), -vec3i(1i), below);
}

// Compares with a search over time on small integer boxes. Speeds are at most 4,
// so contact begins at a multiple of 1/12, and testing each of those finds the
// exact first one. Halfway back to the previous multiple, the axes still apart
// show which sides may be reported.
//
// Small integers make ties, grazes, contact at both ends, sliding, zero motion
// and empty boxes common.
//
// The first component counts the cases where the library was wrong. The second
// checks only this test's own generator: it counts the kinds of case that came
// up too rarely to be covered, and no library bug can change it.
@expects(vec2u(0u))
fn test_box_sweep_3d_matches_integer_search() -> vec2u {
    var failures = 0u;
    var hits = 0u;
    var misses = 0u;
    var ties = 0u;
    var at_end = 0u;
    var pressed = 0u;
    var unpressed = 0u;
    var empties = 0u;
    for(var n = 0u; n < 6000u; n++) {
        // Pick low corners from -4 to 3 and speeds from -4 to 4. Sizes run from
        // 0 to 4 for the moving box and 0 to 3 for the still one. Every 16th
        // moving box is one smaller, so it can be empty.
        var a_low: vec3i;
        var a_high: vec3i;
        var b_low: vec3i;
        var b_high: vec3i;
        var motion: vec3i;
        for(var axis = 0u; axis < 3u; axis++) {
            let random = lowbias32(n * 4u + axis + 1u);
            a_low[axis] = i32(random & 7u) - 4i;
            b_low[axis] = i32((random >> 3u) & 7u) - 4i;
            a_high[axis] = a_low[axis] + i32((random >> 6u) & 31u) % 5i
                - select(0i, 1i, n % 16u == 0u);
            b_high[axis] = b_low[axis] + i32((random >> 11u) & 31u) % 4i;
            motion[axis] = i32((random >> 16u) & 255u) % 9i - 4i;
        }
        let empty = any(a_low > a_high);

        // Search for the first multiple of 1/12 at which the boxes touch.
        var first = -1i;
        for(var k = 0i; k <= 12i && first < 0i; k++) {
            if !empty
                && all(sides_at_3d(a_low, a_high, motion, b_low, b_high, 2i * k) == vec3i(0i)) {
                first = k;
            }
        }
        let sides = vec3f(sides_at_3d(a_low, a_high, motion, b_low, b_high, 2i * first - 1i));

        // Swap the boxes too: that reverses the motion and the normal.
        let moving = Box_3d_f32(vec3f(a_low), vec3f(a_high));
        let still = Box_3d_f32(vec3f(b_low), vec3f(b_high));
        let forward = box_sweep_3d(moving, vec3f(motion), still);
        let swapped = box_sweep_3d(still, -vec3f(motion), moving);
        var matches: bool;
        if first < 0i {
            matches = misses_3d(forward) && misses_3d(swapped);
        } else {
            // Scaling by 12 makes the exact time an integer. Never late, and
            // early by the documented 2^-19 plus the rounding of that product.
            let early = f32(first) - vec2f(forward.t, swapped.t) * 12.0;
            let in_time = all(early >= vec2f(0.0)) && all(early <= vec2f(f32(first) * 2.2e-06));
            let sides_match = is_one_side_3d(forward.normal, sides)
                && is_one_side_3d(swapped.normal, -sides);
            let found = box_overlaps_3d_f32(box_sweep_bounds_3d(moving, vec3f(motion)), still);
            matches = forward.hit && swapped.hit && in_time && sides_match && found;
        }
        failures += u32(!matches);

        // Count how often each kind of case came up.
        let side_count = dot(abs(sides), vec3f(1.0));
        hits += u32(first > 0i);
        misses += u32(first < 0i && !empty);
        ties += u32(first > 0i && side_count > 1.0);
        at_end += u32(first == 12i);
        pressed += u32(first == 0i && side_count > 0.0);
        unpressed += u32(first == 0i && side_count == 0.0);
        empties += u32(empty);
    }

    // Generator check only: each kind needs a fair number of cases.
    var rare = u32(hits <= 100u) + u32(misses <= 100u) + u32(ties <= 10u) + u32(at_end <= 10u);
    rare += u32(pressed <= 10u) + u32(unpressed <= 100u) + u32(empties <= 100u);
    return vec2u(failures, rare);
}

// Presses a box onto a floor for 500 steps while it slides along x, following
// the documented recipe: keep the nearest hit with a nonzero normal, stop `gap`
// before it, then slide with the rest of the motion. The floor is a row of
// boxes, so the path crosses many seams. All sizes are multiples of `scale`.
//
// The box is stored as a centre, so its corners are rounded again at each step.
//
// Returns whether the box stayed above the floor, ended close to it, and slid
// the whole way without catching on a seam.
fn slides_on_floor_3d(origin: f32, scale: f32, gap: f32) -> vec3<bool> {
    let half_size = vec3f(0.3) * scale;
    let motion = vec3f(0.37, -0.61, 0.11) * scale;
    let start = vec3f(origin) + vec3f(0.0, 5.0, 0.0) * scale;
    var centre = start;
    var above = true;
    for(var frame = 0u; frame < 500u; frame++) {
        var remaining = motion;
        for(var leg = 0u; leg < 2u; leg++) {
            // Find the nearest floor box that blocks the motion.
            let moving = Box_3d_f32(centre - half_size, centre + half_size);
            var nearest = 1.0;
            var normal = vec3f(0.0);
            let below = floor((centre.x - origin) / (8.0 * scale));
            for(var offset = -1.0; offset <= 1.0; offset += 1.0) {
                let tile_x = origin + (below + offset) * 8.0 * scale;
                let tile = Box_3d_f32(
                        vec3f(tile_x, origin - scale, origin - 512.0 * scale),
                        vec3f(tile_x + 8.0 * scale, origin, origin + 512.0 * scale),
                    );
                let sweep = box_sweep_3d(moving, remaining, tile);
                if any(sweep.normal != vec3f(0.0)) && sweep.t < nearest {
                    nearest = sweep.t;
                    normal = sweep.normal;
                }
            }

            // Stop short of it, then keep only the motion along its surface.
            if any(normal != vec3f(0.0)) {
                nearest = max(nearest - gap / abs(dot(remaining, normal)), 0.0);
            }
            centre += remaining * nearest;
            let rest = remaining * (1.0 - nearest);
            remaining = rest - normal * dot(rest, normal);
        }
        above = above && centre.y - half_size.y > origin;
    }

    // The slide is 500 steps of 0.37. Allow 1% for rounding of the centre.
    let height = centre.y - half_size.y - origin;
    let slide = (centre.x - start.x) / scale;
    return vec3(above, height < 2.0 * gap, abs(slide - 185.0) < 1.85);
}

@expects(vec3<bool>(true))
fn test_box_sweep_3d_pressed_box_slides_on_floor() -> vec3<bool> {
    return slides_on_floor_3d(0.0, 1.0, 0.001);
}

// At 2^20, neighbouring `f32` values are 1/8 apart. The gap is eight times that.
@expects(vec3<bool>(true))
fn test_box_sweep_3d_pressed_box_slides_on_floor_at_large_coordinates() -> vec3<bool> {
    return slides_on_floor_3d(1048576.0, 64.0, 1.0);
}

// Paths that touch the still box at exactly one time, t = 1 - s, where one
// axis stops overlapping just as another starts. The moving box starts at s on
// one axis and m * s on the other and moves by (1, m), so all inputs are exact,
// but the two computed times usually differ and a direct comparison misses.
// Returns the number of paths missed, given the wrong side, or given a time
// too late or too early.
fn graze_failures_3d(mirror: vec3f) -> u32 {
    var failures = 0u;
    for(var m = 3.0; m <= 7.0; m += 2.0) {
        for(var k = 20; k <= 30; k++) {
            for(var a = 1.0; a <= 64.0; a += 1.0) {
                let s = ldexp(a, -k);

                let moving_low = vec3f(s, -1.0, -1.0) * mirror;
                let moving_high = vec3f(2.0, m * s, 1.0) * mirror;
                let still_low = vec3f(-1.0, m, -8.0) * mirror;
                let still_high = vec3f(1.0, m + 7.0, 8.0) * mirror;
                let motion = vec3f(1.0, m, 2.0) * mirror;
                let moving = Box_3d_f32(min(moving_low, moving_high), max(moving_low, moving_high));
                let still = Box_3d_f32(min(still_low, still_high), max(still_low, still_high));
                let sweep = box_sweep_3d(moving, motion, still);

                // `1 - t` is exact here, so comparing it with `s` is too.
                let left = 1.0 - sweep.t;
                let in_time = left >= s && left <= s + 1.9073486328125e-06;
                let side_matches = all(sweep.normal == vec3f(0.0, -1.0, 0.0) * mirror);
                failures += u32(!(sweep.hit && in_time && side_matches));
            }
        }
    }
    return failures;
}

@expects(vec4u(0u))
fn test_box_sweep_3d_exact_grazes_hit() -> vec4u {
    return vec4u(
            graze_failures_3d(vec3f(1.0, 1.0, 1.0)),
            graze_failures_3d(vec3f(-1.0, 1.0, 1.0)),
            graze_failures_3d(vec3f(1.0, -1.0, 1.0)),
            graze_failures_3d(vec3f(-1.0, -1.0, 1.0)),
        );
}

// Boxes one `f32` apart, or overlapping by one, must not be mistaken for each
// other: `t` is 0 only when the boxes share a point at the start.
@expects(vec4<bool>(true))
fn test_box_sweep_3d_start_is_exact() -> vec4<bool> {
    let still = Box_3d_f32(vec3f(1.0), vec3f(2.0));
    let apart = Box_3d_f32(vec3f(0.0), vec3f(0.99999994));
    let touching = Box_3d_f32(vec3f(0.0), vec3f(1.0));
    let inside = Box_3d_f32(vec3f(0.0), vec3f(1.0000001));
    let from_apart = box_sweep_3d(apart, vec3f(1.0), still);
    return vec4(
            from_apart.hit && from_apart.t > 0.0 && from_apart.t <= 5.9604644775390625e-08,
            misses_3d(box_sweep_3d(apart, vec3f(0.0), still)),
            hits_3d(box_sweep_3d(touching, vec3f(1.0), still), 0.0, vec3f(-1.0)),
            hits_3d(box_sweep_3d(inside, vec3f(1.0), still), 0.0, vec3f(0.0)),
        );
}

// The `box_empty` corners are the largest finite values, so a careless
// subtraction overflows. An empty box never hits and its path is itself.
@expects(vec4<bool>(true))
fn test_box_sweep_3d_box_empty() -> vec4<bool> {
    let empty = box_empty_3d_f32();
    let unit = Box_3d_f32(vec3f(0.0), vec3f(1.0));
    let path = box_sweep_bounds_3d(empty, vec3f(-3.0));
    return vec4(
            misses_3d(box_sweep_3d(empty, vec3f(1.0), unit)),
            misses_3d(box_sweep_3d(unit, vec3f(1.0), empty)),
            misses_3d(box_sweep_3d(empty, vec3f(0.0), empty)),
            all(path.low == empty.low) && all(path.high == empty.high),
        );
}

// Near 2^24 the exact path ends halfway between two `f32` values, and rounding
// to the nearest one would leave its last point outside.
@expects(vec4<bool>(true))
fn test_box_sweep_bounds_3d_covers_rounded_end() -> vec4<bool> {
    let box = Box_3d_f32(vec3f(-16777216.0), vec3f(16777216.0));
    let up = box_sweep_bounds_3d(box, vec3f(1.0));
    let down = box_sweep_bounds_3d(box, vec3f(-1.0));
    return vec4(
            all(up.high >= vec3f(16777218.0)) && all(up.high <= vec3f(16777220.0)),
            all(up.low == box.low),
            all(down.low <= vec3f(-16777218.0)) && all(down.low >= vec3f(-16777220.0)),
            all(down.high == box.high),
        );
}

// The awkward cases one by one in 3D, against a still box from (0, 0, 0) to
// (4, 4, 4). Rows give a test name, the moving box, its motion, the exact time
// and the possible sides.

@expects(true)
fn test_box_sweep_3d_face() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(-3.0, 1.0, 1.0), vec3f(-1.0, 2.0, 2.0)),
            vec3f(2.0, 0.5, 0.0),
            still,
        );
    return hits_3d(sweep, 0.5, vec3f(-1.0, 0.0, 0.0));
}

@expects(true)
fn test_box_sweep_3d_face_from_above() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 6.0, 1.0), vec3f(2.0, 7.0, 2.0)),
            vec3f(0.0, -8.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.25, vec3f(0.0, 1.0, 0.0));
}

@expects(true)
fn test_box_sweep_3d_contact_at_end() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 1.0, -3.0), vec3f(2.0, 2.0, -2.0)),
            vec3f(0.0, 0.0, 2.0),
            still,
        );
    return hits_3d(sweep, 1.0, vec3f(0.0, 0.0, -1.0));
}

@expects(true)
fn test_box_sweep_3d_edge_head_on() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(-2.0, -2.0, 1.0), vec3f(-1.0, -1.0, 2.0)),
            vec3f(2.0, 2.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.5, vec3f(-1.0, -1.0, 0.0));
}

@expects(true)
fn test_box_sweep_3d_corner_head_on() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(5.0, -2.0, 5.0), vec3f(6.0, -1.0, 6.0)),
            vec3f(-4.0, 4.0, -4.0),
            still,
        );
    return hits_3d(sweep, 0.25, vec3f(1.0, -1.0, 1.0));
}

@expects(true)
fn test_box_sweep_3d_edge_graze() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(-2.0, 3.0, 1.0), vec3f(-1.0, 5.0, 2.0)),
            vec3f(4.0, 4.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.25, vec3f(-1.0, 0.0, 0.0));
}

@expects(true)
fn test_box_sweep_3d_touching_pressed() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 4.0, 1.0), vec3f(2.0, 5.0, 2.0)),
            vec3f(1.0, -1.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.0, vec3f(0.0, 1.0, 0.0));
}

@expects(true)
fn test_box_sweep_3d_touching_leaving() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 4.0, 1.0), vec3f(2.0, 5.0, 2.0)),
            vec3f(1.0, 1.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.0, vec3f(0.0));
}

@expects(true)
fn test_box_sweep_3d_touching_sliding() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 4.0, 1.0), vec3f(2.0, 5.0, 2.0)),
            vec3f(1.0, 0.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.0, vec3f(0.0));
}

@expects(true)
fn test_box_sweep_3d_touching_no_motion() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 4.0, 1.0), vec3f(2.0, 5.0, 2.0)),
            vec3f(0.0),
            still,
        );
    return hits_3d(sweep, 0.0, vec3f(0.0));
}

@expects(true)
fn test_box_sweep_3d_overlapping() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 3.0, 1.0), vec3f(2.0, 5.0, 2.0)),
            vec3f(1.0, -1.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.0, vec3f(0.0));
}

@expects(true)
fn test_box_sweep_3d_overlapping_no_motion() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(1.0, 3.0, 1.0), vec3f(2.0, 5.0, 2.0)),
            vec3f(0.0),
            still,
        );
    return hits_3d(sweep, 0.0, vec3f(0.0));
}

@expects(true)
fn test_box_sweep_3d_sliding_into_flush_side() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(-3.0, 4.0, 1.0), vec3f(-1.0, 5.0, 2.0)),
            vec3f(2.0, 0.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.5, vec3f(-1.0, 0.0, 0.0));
}

@expects(true)
fn test_box_sweep_3d_passing_right_through() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(-101.0, 1.0, 1.0), vec3f(-100.0, 2.0, 2.0)),
            vec3f(400.0, 0.0, 0.0),
            still,
        );
    return hits_3d(sweep, 0.25, vec3f(-1.0, 0.0, 0.0));
}

@expects(true)
fn test_box_sweep_3d_point() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    let sweep = box_sweep_3d(
            Box_3d_f32(vec3f(2.0, 2.0, 8.0), vec3f(2.0, 2.0, 8.0)),
            vec3f(0.0, 0.0, -8.0),
            still,
        );
    return hits_3d(sweep, 0.5, vec3f(0.0, 0.0, 1.0));
}

// Paths that stay clear of the same still box. `just_past_edge` and
// `just_short` clear it by 2^-16 in relative time, four times the documented
// margin for a false hit, so widening the times much further would fail them.

@expects(true)
fn test_box_sweep_3d_miss_just_past_edge() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    return misses_3d(
            box_sweep_3d(
                Box_3d_f32(vec3f(-2.0, 3.0000152587890625, 1.0), vec3f(-1.0, 5.0, 2.0)),
                vec3f(4.0, 4.0, 0.0),
                still,
            ),
        );
}

@expects(true)
fn test_box_sweep_3d_miss_just_short() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    return misses_3d(
            box_sweep_3d(
                Box_3d_f32(vec3f(-3.0, 1.0, 1.0), vec3f(-1.0, 2.0, 2.0)),
                vec3f(0.9999847412109375, 0.0, 0.0),
                still,
            ),
        );
}

@expects(true)
fn test_box_sweep_3d_miss_stops_short() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    return misses_3d(
            box_sweep_3d(
                Box_3d_f32(vec3f(-3.0, 1.0, 1.0), vec3f(-1.0, 2.0, 2.0)),
                vec3f(0.9999, 0.0, 0.0),
                still,
            ),
        );
}

@expects(true)
fn test_box_sweep_3d_miss_moving_away() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    return misses_3d(
            box_sweep_3d(
                Box_3d_f32(vec3f(-3.0, 1.0, 1.0), vec3f(-1.0, 2.0, 2.0)),
                vec3f(-2.0, 0.0, 0.0),
                still,
            ),
        );
}

@expects(true)
fn test_box_sweep_3d_miss_beside() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    return misses_3d(
            box_sweep_3d(
                Box_3d_f32(vec3f(-3.0, 4.0000005, 1.0), vec3f(-1.0, 5.0, 2.0)),
                vec3f(9.0, 0.0, 0.0),
                still,
            ),
        );
}

@expects(true)
fn test_box_sweep_3d_miss_past_edge() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    return misses_3d(
            box_sweep_3d(
                Box_3d_f32(vec3f(-2.0, 3.001, 1.0), vec3f(-1.0, 5.0, 2.0)),
                vec3f(4.0, 4.0, 0.0),
                still,
            ),
        );
}

@expects(true)
fn test_box_sweep_3d_miss_no_motion() -> bool {
    let still = Box_3d_f32(vec3f(0.0), vec3f(4.0));
    return misses_3d(
            box_sweep_3d(
                Box_3d_f32(vec3f(-3.0, 1.0, 1.0), vec3f(-1.0, 2.0, 2.0)),
                vec3f(0.0),
                still,
            ),
        );
}
