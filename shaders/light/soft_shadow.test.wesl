// Generated from src/shaders/light/soft_shadow.test.wesl.j2. Do not edit.
import nibe_gpu::light::soft_shadow::{
    soft_shadow_begin,
    soft_shadow_done,
    soft_shadow_jitter,
    soft_shadow_point,
    soft_shadow_step,
    soft_shadow_visibility
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec3f};
import nibe_gpu::sdf::primitives::{sdf_box_3d, sdf_plane, sdf_sphere};

// The reference values measure how much of the light is visible from the
// shaded point. They use solid angle, the area the light would cover on a
// unit sphere around that point.
//
// The calculation used double precision in NumPy 2.4.4. It divided the light
// into 20001 rings around its centre, calculated the hidden fraction of each
// ring analytically and weighted each ring by its solid angle. A wall hides
// directions below the plane through its top edge and the shaded point.
// A ball hides a cone of directions.
//
// Unless specified otherwise, the shaded point is the origin and the light
// has centre (4, 0, 0) and radius 0.5. At distance t along the ray, the
// estimated cone radius is 0.125 t.

const light = vec3f(4.0, 0.0, 0.0);

// Signed distance to a box used as a wall. It spans x = 1 to x = 3
// and extends 100 units down from `top`.
fn wall_distance(point: vec3f, top: f32) -> f32 {
    return sdf_box_3d(point - vec3f(2.0, top - 50.0, 0.0), vec3f(1.0, 50.0, 50.0));
}

// Short steps keep sampling error small so the test mainly measures
// the error from treating the wall's outline as a straight edge.
fn wall_visibility(top: f32) -> f32 {
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.02, 0.02, 0.05);
    for(var i = 0u; i < 256u && !soft_shadow_done(ray); i++) {
        ray = soft_shadow_step(ray, wall_distance(soft_shadow_point(ray), top));
    }
    return soft_shadow_visibility(ray);
}

// Estimate how much of the light is visible above the wall using the
// step settings from the module example.
fn wall_visibility_example(top: f32) -> f32 {
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.15, 0.15, 4.0);
    for(var i = 0u; i < 32u && !soft_shadow_done(ray); i++) {
        ray = soft_shadow_step(ray, wall_distance(soft_shadow_point(ray), top));
    }
    return soft_shadow_visibility(ray);
}

// Estimate visibility in the example scene, where a ball of radius 0.3
// hangs above the ground.
fn example_visibility(point: vec3f, light_centre: vec3f, light_radius: f32) -> f32 {
    let max_step = distance(point, light_centre);
    var ray = soft_shadow_begin(point, light_centre, light_radius, 0.15, 0.15, max_step);
    for(var i = 0u; i < 32u && !soft_shadow_done(ray); i++) {
        let sample = soft_shadow_point(ray);
        let ground = sdf_plane(sample, vec3f(0.0, 1.0, 0.0), 0.0);
        ray = soft_shadow_step(ray, min(ground, sdf_sphere(sample - vec3f(0.0, 0.5, 0.0), 0.3)));
    }
    return soft_shadow_visibility(ray);
}

// The first ray should reach the ball and find the light fully hidden,
// even after taking many short steps close to the ground. Moving both
// the point and the light to one side should leave the light fully visible.
@expects(vec2f(0.0, 1.0))
fn test_soft_shadow_example_scene() -> vec2f {
    return vec2f(
            example_visibility(vec3f(-3.0, 0.0, 0.0), vec3f(1.0, 0.5, 0.0), 0.125),
            example_visibility(vec3f(-3.0, 0.0, 2.0), vec3f(1.0, 0.5, 2.0), 0.125),
        );
}

// Place the ball's centre 2 units from the origin. The directions to the
// ball and the light differ by `angle` radians.
fn ball_visibility(radius: f32, angle: f32) -> f32 {
    let centre = 2.0 * vec3f(cos(angle), sin(angle), 0.0);
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.02, 0.02, 0.05);
    for(var i = 0u; i < 256u && !soft_shadow_done(ray); i++) {
        ray = soft_shadow_step(ray, sdf_sphere(soft_shadow_point(ray) - centre, radius));
    }
    return soft_shadow_visibility(ray);
}

// The ray clears the wall. Raising the top edge towards the light's
// centre should leave progressively less of the lower half visible.
@expects(vec4<bool>(true))
fn test_soft_shadow_wall_outer_half() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_abs_f32(wall_visibility(-0.36), 0.9939, 0.003),
            approx_eq_abs_f32(wall_visibility(-0.27), 0.9130, 0.003),
            approx_eq_abs_f32(wall_visibility(-0.18), 0.7921, 0.003),
            approx_eq_abs_f32(wall_visibility(-0.09), 0.6507, 0.003),
        );
}

// The ray enters the wall. Raising the edge above the light's centre
// should reduce visibility from below half to almost zero.
@expects(vec4<bool>(true))
fn test_soft_shadow_wall_inner_half() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_abs_f32(wall_visibility(0.03), 0.3493, 0.007),
            approx_eq_abs_f32(wall_visibility(0.06), 0.2079, 0.02),
            approx_eq_abs_f32(wall_visibility(0.09), 0.0870, 0.04),
            approx_eq_abs_f32(wall_visibility(0.12), 0.0061, 0.03),
        );
}

// Check both extremes, with the wall below the light and then covering it.
@expects(vec2f(1.0, 0.0))
fn test_soft_shadow_wall_clear_and_hidden() -> vec2f {
    return vec2f(wall_visibility(-0.45), wall_visibility(0.15));
}

// Here the wall spans x = 1 to x = 2 and the light's radius is 3/8 of
// the distance to its centre.
fn wide_light_visibility(top: f32) -> f32 {
    var ray = soft_shadow_begin(vec3f(0.0), light, 1.5, 0.01, 0.01, 0.02);
    for(var i = 0u; i < 512u && !soft_shadow_done(ray); i++) {
        let point = soft_shadow_point(ray) - vec3f(1.5, top - 50.0, 0.0);
        ray = soft_shadow_step(ray, sdf_box_3d(point, vec3f(0.5, 50.0, 50.0)));
    }
    return soft_shadow_visibility(ray);
}

// Check three wall heights with a wide light. The largest measured error
// was 0.075 at a height of about 0.365, close to the third height tested.
@expects(vec3<bool>(true))
fn test_soft_shadow_wide_light() -> vec3<bool> {
    return vec3<bool>(
            approx_eq_abs_f32(wide_light_visibility(-0.4), 0.80934, 0.01),
            approx_eq_abs_f32(wide_light_visibility(0.1), 0.33864, 0.01),
            approx_eq_abs_f32(wide_light_visibility(0.35), 0.02656, 0.08),
        );
}

// Check four wall heights using the example's step settings. Across all
// heights measured, the error peaked at 0.042 near the third height tested.
@expects(vec4<bool>(true))
fn test_soft_shadow_wall_example_settings() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_abs_f32(wall_visibility_example(-0.27), 0.9130, 0.045),
            approx_eq_abs_f32(wall_visibility_example(-0.09), 0.6507, 0.045),
            approx_eq_abs_f32(wall_visibility_example(0.09), 0.0870, 0.045),
            approx_eq_abs_f32(wall_visibility_example(0.12), 0.0061, 0.045),
        );
}

// Count the steps to a point light 3 units away, giving up after 1100, which
// is more than any case here allows. The ray stays so close to a surface that
// each step is `min_step` before jitter.
fn steps_along_surface(min_step: f32, random: f32) -> u32 {
    var ray = soft_shadow_begin(vec3f(0.0), vec3f(3.0, 0.0, 0.0), 0.0, 0.0, min_step, 3.0);
    ray = soft_shadow_jitter(ray, random);
    var steps = 0u;
    for(var i = 0u; i < 1100u && !soft_shadow_done(ray); i++) {
        ray = soft_shadow_step(ray, 0.000001);
        steps++;
    }
    return steps;
}

// For a limit of `n` steps, set `min_step` to the distance divided by
// `n - 1`. Try limits of 11 and 1000 steps without jitter, then 11 with
// maximum jitter, doubling `min_step` to compensate.
@expects(vec3<bool>(true))
fn test_soft_shadow_finishes_within_limit() -> vec3<bool> {
    let steps = vec3u(
            steps_along_surface(0.3, 0.0),
            steps_along_surface(3.0 / 999.0, 0.0),
            steps_along_surface(0.6, 1.0),
        );
    // Allow one extra step for rounding. Fewer than 10, 999 or 10 steps,
    // respectively, would mean the ray advanced too far.
    return (steps >= vec3u(10u, 999u, 10u)) & (steps <= vec3u(11u, 1000u, 11u));
}

// Near the light, rounding could leave the ray in place. A step of one
// millionth of the distance to the light should still advance the ray
// even when jitter halves it.
@expects(true)
fn test_soft_shadow_smallest_step_moves() -> bool {
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.0, 3.99, 0.000004, 4.0);
    ray = soft_shadow_jitter(ray, 1.0);
    let before = soft_shadow_point(ray).x;
    return soft_shadow_point(soft_shadow_step(ray, 0.0000001)).x > before;
}

// From the origin the balls look 4, 2, 1 and 0.5 times as wide as the
// light. Each position is near the largest measured error for that size.
// The tolerances come from the accuracy table.
@expects(vec4<bool>(true))
fn test_soft_shadow_ball_error_bounds() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_abs_f32(ball_visibility(0.96115184, 0.492359), 0.4791, 0.03),
            approx_eq_abs_f32(ball_visibility(0.49607837, 0.236332), 0.4810, 0.06),
            approx_eq_abs_f32(ball_visibility(0.25, 0.078777), 0.3930, 0.13),
            approx_eq_abs_f32(ball_visibility(0.12524583, 0.0), 0.7498, 0.56),
        );
}

// All four balls leave most of the light visible when their outlines
// barely overlap its rim.
@expects(vec4<bool>(true))
fn test_soft_shadow_ball_grazes_light() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_abs_f32(ball_visibility(0.96115184, 0.590831), 0.9196, 0.008),
            approx_eq_abs_f32(ball_visibility(0.49607837, 0.354499), 0.9655, 0.008),
            approx_eq_abs_f32(ball_visibility(0.25, 0.236332), 0.9837, 0.008),
            approx_eq_abs_f32(ball_visibility(0.12524583, 0.177249), 0.9914, 0.008),
        );
}

// The ground passes through the shaded point and hides the part of the
// light below the horizon. `rise` is the sine of the ground's angle of
// inclination towards the light.
fn ground_visibility(rise: f32) -> f32 {
    let normal = vec3f(-rise, sqrt(1.0 - rise * rise), 0.0);
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.05, 0.05, 1.0);
    for(var i = 0u; i < 24u && !soft_shadow_done(ray); i++) {
        ray = soft_shadow_step(ray, sdf_plane(soft_shadow_point(ray), normal, 0.0));
    }
    return soft_shadow_visibility(ray);
}

// Tilting the ground upwards should hide more of the light at each angle.
@expects(vec4<bool>(true))
fn test_soft_shadow_ground_horizon() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_abs_f32(ground_visibility(-0.1), 0.94752, 0.001),
            approx_eq_abs_f32(ground_visibility(-0.05), 0.74691, 0.001),
            approx_eq_abs_f32(ground_visibility(0.05), 0.25309, 0.001),
            approx_eq_abs_f32(ground_visibility(0.1), 0.05248, 0.001),
        );
}

// At distance 1 the cone radius is 0.125. The three samples put the edge
// at signed offsets of 1/2, 0 and -1/2 of that radius from the centre.
// The visible fractions of the disc are 1/2 + (sqrt(3)/4 + pi/6) / pi,
// 1/2 and one minus the first fraction.
@expects(vec3<bool>(true))
fn test_soft_shadow_step_cone_ratio() -> vec3<bool> {
    let ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 1.0, 0.1, 1.0);
    return vec3<bool>(
            approx_eq_abs_f32(
                soft_shadow_visibility(soft_shadow_step(ray, 0.0625)),
                0.8044989,
                0.0001,
            ),
            approx_eq_abs_f32(soft_shadow_visibility(soft_shadow_step(ray, 0.0)), 0.5, 0.0001),
            approx_eq_abs_f32(
                soft_shadow_visibility(soft_shadow_step(ray, -0.0625)),
                0.1955011,
                0.0001,
            ),
        );
}

// A clear second sample should preserve the partial shadow found first.
@expects(true)
fn test_soft_shadow_step_keeps_darkest() -> bool {
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 1.0, 0.1, 1.0);
    ray = soft_shadow_step(ray, 0.0625);
    ray = soft_shadow_step(ray, 2.0);
    return approx_eq_abs_f32(soft_shadow_visibility(ray), 0.8044989, 0.0001);
}

// Measure one step with a minimum length of 0.25 and a usual maximum of 1.
// Even 0.5 units inside an object, the sample leaves part of this wide
// light visible, so the next sample position is still valid in these cases.
fn step_length(scene_distance: f32, max_step: f32) -> f32 {
    let ray = soft_shadow_begin(vec3f(0.0), vec3f(16.0, 0.0, 0.0), 12.0, 1.0, 0.25, max_step);
    return soft_shadow_point(soft_shadow_step(ray, scene_distance)).x - 1.0;
}

// Check distances below, within and above the step limits.
@expects(array<f32, 5>(0.25, 0.5, 1.0, 0.5, 0.25))
fn test_soft_shadow_step_limits() -> array<f32, 5> {
    return array<f32, 5>(
            step_length(0.125, 1.0),
            step_length(0.5, 1.0),
            step_length(8.0, 1.0),
            // A depth of 0.5 inside the object should advance the ray by 0.5.
            step_length(-0.5, 1.0),
            // When the limits conflict, `min_step` (0.25) takes precedence.
            step_length(8.0, 0.125),
        );
}

// Jitter scales the capped step of 1 to 1, 0.75 and 0.5.
@expects(vec3f(1.0, 0.75, 0.5))
fn test_soft_shadow_jitter_step_length() -> vec3f {
    let ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 1.0, 0.25, 1.0);
    return vec3f(
            soft_shadow_point(soft_shadow_step(soft_shadow_jitter(ray, 0.0), 8.0)).x,
            soft_shadow_point(soft_shadow_step(soft_shadow_jitter(ray, 0.5), 8.0)).x,
            soft_shadow_point(soft_shadow_step(soft_shadow_jitter(ray, 1.0), 8.0)).x,
        ) - 1.0;
}

// Measure `start` from the shaded point along the ray, including when
// the ray runs diagonally from a point away from the origin.
@expects(vec2<bool>(true))
fn test_soft_shadow_first_point() -> vec2<bool> {
    let along_y = soft_shadow_begin(vec3f(1.0, 2.0, 3.0), vec3f(1.0, 7.0, 3.0), 0.5, 0.5, 0.1, 1.0);
    // The offset (2, -3, 6) has length 7, so 3.5 places the sample halfway.
    let diagonal = soft_shadow_begin(
            vec3f(1.0, 2.0, 3.0),
            vec3f(3.0, -1.0, 9.0),
            0.5,
            3.5,
            0.1,
            1.0,
        );
    return vec2<bool>(
            approx_eq_abs_vec3f(soft_shadow_point(along_y), vec3f(1.0, 2.5, 3.0), 0.000001),
            approx_eq_abs_vec3f(soft_shadow_point(diagonal), vec3f(2.0, 0.5, 6.0), 0.000002),
        );
}

// Zero and negative offsets sample the plane itself and give full shadow.
// A positive offset moves the sample off the plane into full light.
@expects(vec3f(0.0, 0.0, 1.0))
fn test_soft_shadow_start_offset() -> vec3f {
    let normal = vec3f(1.0, 0.0, 0.0);
    let zero = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.0, 0.1, 1.0);
    let negative = soft_shadow_begin(vec3f(0.0), light, 0.5, -1.0, 0.1, 1.0);
    let positive = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.1, 0.1, 1.0);
    return vec3f(
            soft_shadow_visibility(
                soft_shadow_step(zero, sdf_plane(soft_shadow_point(zero), normal, 0.0)),
            ),
            soft_shadow_visibility(
                soft_shadow_step(negative, sdf_plane(soft_shadow_point(negative), normal, 0.0)),
            ),
            soft_shadow_visibility(
                soft_shadow_step(positive, sdf_plane(soft_shadow_point(positive), normal, 0.0)),
            ),
        );
}

// Vary the light radius and the height of a ball of radius 0.5 centred
// at (2, height, 0).
fn ball_shadow(light_radius: f32, height: f32) -> f32 {
    var ray = soft_shadow_begin(vec3f(0.0), light, light_radius, 0.05, 0.05, 1.0);
    for(var i = 0u; i < 48u && !soft_shadow_done(ray); i++) {
        ray = soft_shadow_step(
                ray,
                sdf_sphere(soft_shadow_point(ray) - vec3f(2.0, height, 0.0), 0.5),
            );
    }
    return soft_shadow_visibility(ray);
}

// The ray hits the ball at height 0.45 and misses at 0.55. Both zero
// and negative light radii should give the same hard shadow.
@expects(vec4f(0.0, 1.0, 0.0, 1.0))
fn test_soft_shadow_point_light() -> vec4f {
    return vec4f(
            ball_shadow(0.0, 0.45),
            ball_shadow(0.0, 0.55),
            ball_shadow(-0.5, 0.45),
            ball_shadow(-0.5, 0.55),
        );
}

// The light's near surface is 3.5 units away. Starting there or beyond
// should give visibility 1 without sampling. Starting just short of it
// should leave room for one sample.
@expects(vec3<bool>(true))
fn test_soft_shadow_start_beyond_light() -> vec3<bool> {
    let at_surface = soft_shadow_begin(vec3f(0.0), light, 0.5, 3.5, 0.1, 1.0);
    let beyond = soft_shadow_begin(vec3f(0.0), light, 0.5, 5.0, 0.1, 1.0);
    let before = soft_shadow_begin(vec3f(0.0), light, 0.5, 3.4375, 0.1, 1.0);
    return vec3<bool>(
            soft_shadow_done(at_surface) && soft_shadow_visibility(at_surface) == 1.0,
            soft_shadow_done(beyond) && soft_shadow_visibility(beyond) == 1.0,
            !soft_shadow_done(before),
        );
}

// Sampling should finish immediately with full visibility inside the
// light, on its surface and at the position of a point light.
@expects(vec3<bool>(true))
fn test_soft_shadow_point_inside_light() -> vec3<bool> {
    let inside = soft_shadow_begin(vec3f(3.75, 0.0, 0.0), light, 0.5, 0.1, 0.1, 1.0);
    let surface = soft_shadow_begin(vec3f(3.5, 0.0, 0.0), light, 0.5, 0.1, 0.1, 1.0);
    let centre = soft_shadow_begin(light, light, 0.0, 0.1, 0.1, 1.0);
    return vec3<bool>(
            soft_shadow_done(inside) && soft_shadow_visibility(inside) == 1.0,
            soft_shadow_done(surface) && soft_shadow_visibility(surface) == 1.0,
            soft_shadow_done(centre) && soft_shadow_visibility(centre) == 1.0,
        );
}

// A ball inside the light can dim it, but the ray should stop before
// entering the ball. The same ball halfway to the centre blocks all light.
@expects(vec2<bool>(true))
fn test_soft_shadow_stops_at_light() -> vec2<bool> {
    var visibility = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        let centre = vec3f(select(2.0, 4.0, k == 0u), 0.0, 0.0);
        var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.01, 0.01, 0.02);
        for(var i = 0u; i < 400u && !soft_shadow_done(ray); i++) {
            ray = soft_shadow_step(ray, sdf_sphere(soft_shadow_point(ray) - centre, 0.3));
        }
        visibility[k] = soft_shadow_visibility(ray);
    }
    // At the light's near surface the cone radius is 0.4375 and the ball
    // is 0.2 units away. This gives a visibility of about 0.78.
    return vec2<bool>(visibility.x > 0.7, visibility.y == 0.0);
}

// The wall should block the whole light and end sampling before x = 2,
// well short of the light.
@expects(true)
fn test_soft_shadow_stops_when_hidden() -> bool {
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.05, 0.05, 1.0);
    var last_sample = vec3f(0.0);
    for(var i = 0u; i < 48u && !soft_shadow_done(ray); i++) {
        last_sample = soft_shadow_point(ray);
        ray = soft_shadow_step(ray, wall_distance(last_sample, 10.0));
    }
    return soft_shadow_done(ray) && soft_shadow_visibility(ray) == 0.0 && last_sample.x > 1.0
        && last_sample.x < 2.0;
}

// After two steps the wall is still ahead. Visibility should still be 1
// and the ray should be ready for another sample.
@expects(vec2<bool>(true))
fn test_soft_shadow_out_of_steps() -> vec2<bool> {
    var ray = soft_shadow_begin(vec3f(0.0), light, 0.5, 0.1, 0.1, 0.3);
    for(var i = 0u; i < 2u && !soft_shadow_done(ray); i++) {
        ray = soft_shadow_step(ray, wall_distance(soft_shadow_point(ray), 10.0));
    }
    return vec2<bool>(!soft_shadow_done(ray), soft_shadow_visibility(ray) == 1.0);
}
