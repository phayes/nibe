// Generated from src/shaders/collectives/raw/histogram_arena.test.wesl.j2. Do not edit.
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::arena::{Arena, allocation_ok, arena_acquire, arena_init, arena_release};
import nibe_gpu::collectives::raw::histogram::{RawWorkgroupHistogram, histogram, histogram_read};

var<workgroup> arena: Arena;
var<workgroup> atomic_words: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_arena_atomic_histograms_survive_nested_claims(ctx: WorkgroupContext) -> vec4<bool> {
    arena_init(&arena, 16u, 0u, ctx);
    let first = arena_acquire(&arena, 7u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(first) {
        let parent = RawWorkgroupHistogram(first.first, 7u);
        let initial = histogram(&atomic_words, parent, 2u, 2u, ctx);
        let second = arena_acquire(&arena, 9u, ctx);
        var nested = false;
        if allocation_ok(second) {
            let counted = histogram(
                    &atomic_words,
                    RawWorkgroupHistogram(second.first, 9u),
                    8u,
                    8u,
                    ctx,
                );
            nested = second.first == 7u && counted.count == WORKGROUP_SIZE;
            arena_release(&arena, second, ctx);
        }
        let kept = histogram_read(&atomic_words, parent, 2u);
        arena_release(&arena, first, ctx);
        let whole = arena_acquire(&arena, 16u, ctx);
        var reused = false;
        if allocation_ok(whole) {
            let counted = histogram(
                    &atomic_words,
                    RawWorkgroupHistogram(whole.first, 16u),
                    15u,
                    15u,
                    ctx,
                );
            reused = whole.first == 0u && counted.count == WORKGROUP_SIZE;
            arena_release(&arena, whole, ctx);
        }
        result = vec4(
                initial.count == WORKGROUP_SIZE,
                nested,
                kept.start == 0u && kept.count == WORKGROUP_SIZE,
                reused,
            );
    }
    return result;
}

// Another user's `f32` data, stored as words in the shared buffer, survives a
// histogram counted in the region after it.
@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1040u)
fn test_arena_data_survives_a_neighbouring_histogram(ctx: WorkgroupContext) -> vec2<bool> {
    arena_init(&arena, ATOMIC_SCRATCH_SIZE, 0u, ctx);
    let data = arena_acquire(&arena, WORKGROUP_SIZE, ctx);
    var result = vec2<bool>(false);
    if allocation_ok(data) {
        atomicStore(&atomic_words[data.first + ctx.index], bitcast<u32>(f32(ctx.index) + 0.5));
        let bins = arena_acquire(&arena, 16u, ctx);
        var counted = false;
        if allocation_ok(bins) {
            let digit = ctx.index % 16u;
            let range = histogram(
                    &atomic_words,
                    RawWorkgroupHistogram(bins.first, 16u),
                    digit,
                    digit,
                    ctx,
                );
            // Lanes below `WORKGROUP_SIZE` whose index leaves remainder `digit`.
            counted = bins.first == WORKGROUP_SIZE
                && range.count == (WORKGROUP_SIZE - digit + 15u) / 16u;
            arena_release(&arena, bins, ctx);
        }
        // Every lane's store lands before any lane reads its neighbour's.
        workgroupBarrier();
        let next = (ctx.index + 1u) % WORKGROUP_SIZE;
        let kept = bitcast<f32>(atomicLoad(&atomic_words[data.first + next])) == f32(next) + 0.5;
        result = vec2(counted, kept);
        arena_release(&arena, data, ctx);
    }
    return result;
}
