const min_normal = 1.1754943508222875e-38;
@group(0) @binding(0) var<storage, read_write> data: array<f32, 40>;
fn ell_f(point: vec2f, radii: vec2f) -> f32 {
    let folded = abs(point);
    let wide = radii.x >= radii.y;
    let scale = max(max(folded.x, folded.y), max(radii.x, radii.y));
    let p = select(folded.yx, folded, wide) / scale;
    let r = select(radii.yx, radii, wide) / scale;
    let product = r * p;
    let spread = (r.x - r.y) * (r.x + r.y);
    if (product.y == 0.0 && product.x <= spread) {
        let along = p.x * p.x / max(spread, min_normal);
        return scale * (p.y - r.y * sqrt(max(1.0 - along, 0.0)));
    }
    let gap = max(spread - product.x, 0.0);
    let cube = pow(max(product.y, min_normal), 2.0 / 3.0) * pow(max(0.5 * spread, min_normal), 1.0 / 3.0);
    var s = max(max(product.y, product.x - spread), cube * sqrt(cube / (cube + gap)));
    for (var i = 0; i < 3; i++) {
        let shift = vec2f(s + spread, s);
        let w = product / shift;
        let squared = dot(w, w);
        s += (squared - 1.0) * squared / ((sqrt(squared) + 1.0) * dot(w * w, 1.0 / shift));
    }
    let shift = vec2f(s + spread, s);
    let q = r * normalize(product / shift);
    let outward = p * vec2f(s / shift.x, 1.0);
    let normal = normalize(outward / max(outward.x, outward.y));
    return scale * dot(p - q, normal);
}


fn work() -> array<f32, 8> {
    var out = array<f32, 8>();
    for (var i = 0u; i < 8u; i++) {
        let b = i * 4u;
        out[i] = ell_f(vec2f(data[b], data[b + 1u]), vec2f(data[b + 2u], data[b + 3u]));
    }
    return out;
}
@compute @workgroup_size(1) fn main() {
    let r = work();
    data[32] = r[0]; data[33] = r[1]; data[34] = r[2]; data[35] = r[3]; data[36] = r[4]; data[37] = r[5]; data[38] = r[6]; data[39] = r[7];
}
