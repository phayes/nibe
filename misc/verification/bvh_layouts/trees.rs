//! CPU construction of every tree layout, used as the reference for the GPU
//! builders and as the input to the search comparison.
use crate::meshes::V;

pub const LEAF: u32 = 1 << 31;
const NONE: u32 = u32::MAX;
const BIG: f32 = 3e38;

/// A box enclosing sorted triangles `first..first + count`.
pub struct Node {
    pub low: V,
    pub high: V,
    pub first: u32,
    pub count: u32,
    /// Empty for a leaf.
    pub kids: Vec<usize>,
}

/// Nodes in any order with the root at zero.
pub struct Tree(pub Vec<Node>);

fn union(a: (V, V), b: (V, V)) -> (V, V) {
    let mut out = a;
    for k in 0..3 {
        out.0[k] = out.0[k].min(b.0[k]);
        out.1[k] = out.1[k].max(b.1[k]);
    }
    out
}

fn area(n: &Node) -> f32 {
    let d = [0, 1, 2].map(|k| n.high[k] - n.low[k]);
    d[0] * d[1] + d[1] * d[2] + d[2] * d[0]
}

/// Splits sorted runs of `run` triangles where their first keys differ.
/// `keys` and `boxes` are in sorted order.
pub fn binary(keys: &[u32], boxes: &[(V, V)], run: usize) -> Tree {
    let units = keys.len().div_ceil(run);
    let prefix = |a: usize, b: usize| {
        let (x, y) = (keys[a * run], keys[b * run]);
        if x == y {
            32 + ((a ^ b) as u32).leading_zeros()
        } else {
            (x ^ y).leading_zeros()
        }
    };
    let mut nodes = vec![];
    fn go(
        nodes: &mut Vec<Node>,
        prefix: &dyn Fn(usize, usize) -> u32,
        boxes: &[(V, V)],
        run: usize,
        a: usize,
        b: usize,
    ) -> usize {
        let at = nodes.len();
        let (first, end) = (a * run, ((b + 1) * run).min(boxes.len()));
        nodes.push(Node {
            low: [0.0; 3],
            high: [0.0; 3],
            first: first as u32,
            count: (end - first) as u32,
            kids: vec![],
        });
        let bounds = if a == b {
            boxes[first..end].iter().copied().reduce(union).unwrap()
        } else {
            // The last unit sharing a longer prefix with `a` than `b` does.
            let common = prefix(a, b);
            let (mut low, mut high) = (a, b);
            while high - low > 1 {
                let mid = low.midpoint(high);
                if prefix(a, mid) > common {
                    low = mid;
                } else {
                    high = mid;
                }
            }
            let kids = vec![
                go(nodes, prefix, boxes, run, a, low),
                go(nodes, prefix, boxes, run, low + 1, b),
            ];
            let bounds = kids
                .iter()
                .map(|&k| (nodes[k].low, nodes[k].high))
                .reduce(union);
            nodes[at].kids = kids;
            bounds.unwrap()
        };
        (nodes[at].low, nodes[at].high) = bounds;
        at
    }
    go(&mut nodes, &prefix, boxes, run, 0, units - 1);
    Tree(nodes)
}

impl Tree {
    /// Turns every subtree of at most `run` triangles into one leaf.
    pub fn fold(mut self, run: u32) -> Self {
        for n in &mut self.0 {
            if n.count <= run {
                n.kids.clear();
            }
        }
        self
    }

    /// Children of `at` after opening the largest ones until there are `width`.
    fn opened(&self, at: usize, width: usize) -> Vec<usize> {
        let mut kids = self.0[at].kids.clone();
        while kids.len() < width {
            let inner = (0..kids.len()).filter(|&i| !self.0[kids[i]].kids.is_empty());
            let Some(i) =
                inner.max_by(|&a, &b| area(&self.0[kids[a]]).total_cmp(&area(&self.0[kids[b]])))
            else {
                break;
            };
            let below = self.0[kids[i]].kids.clone();
            kids.splice(i..=i, below);
        }
        kids
    }

    fn link(&self, at: usize) -> u32 {
        let n = &self.0[at];
        LEAF | ((n.count - 1) << 28) | n.first
    }

    /// Nibe's 64-byte `BvhNode` layout. `plain_ids` gives the object ID for
    /// each sorted position. Without it, IDs encode a run of positions.
    /// `run` places nodes where Nibe's builder does. Otherwise nodes are
    /// packed in depth-first order.
    pub fn nibe(&self, plain_ids: Option<&[u32]>, run: Option<u32>) -> Vec<u32> {
        let mut out: Vec<u32> = vec![];
        let inner = self.0.iter().filter(|n| !n.kids.is_empty()).count();
        out.resize(16 * inner, 0);
        let mut used = 1;
        let mut todo = vec![(0usize, 0u32, 0u32)];
        while let Some((at, index, parent)) = todo.pop() {
            let base = 16 * index as usize;
            let mut flags = 0;
            for (side, &kid) in self.0[at].kids.iter().enumerate() {
                let n = &self.0[kid];
                let link = if n.kids.is_empty() {
                    flags |= 1 << side;
                    plain_ids.map_or(self.link(kid) & !LEAF, |ids| ids[n.first as usize])
                } else {
                    let to = match run {
                        // The left child ends at the split and the right starts after it.
                        Some(r) if side == 0 => (n.first + n.count - 1) / r,
                        Some(r) => n.first / r,
                        None => {
                            used += 1;
                            used - 1
                        }
                    };
                    todo.push((kid, to, index));
                    to
                };
                let b = base + 8 * side;
                for k in 0..3 {
                    out[b + k] = n.low[k].to_bits();
                    out[b + 4 + k] = n.high[k].to_bits();
                }
                out[base + 3 + 4 * side] = link;
            }
            out[base + 11] = parent;
            out[base + 15] = flags;
        }
        out
    }

    /// Wide nodes of `width` 32-byte children in depth-first order, and the
    /// greatest number of children a search can leave waiting on a stack.
    pub fn wide(&self, width: usize) -> (Vec<u32>, usize) {
        let mut out = vec![];
        let mut deepest = 0;
        // Tree node, parent wide node, position in parent, waiting children.
        let mut todo = vec![(0usize, 0u32, 0u32, 0usize)];
        while let Some((at, parent, slot, waiting)) = todo.pop() {
            let index = (out.len() / (8 * width)) as u32;
            if index > 0 {
                out[((parent as usize * width) + slot as usize) * 8 + 3] = index;
            }
            let kids = self.opened(at, width);
            let waiting = waiting + kids.len() - 1;
            deepest = deepest.max(waiting + 1);
            for k in 0..width {
                let extra = [parent, slot].get(k).copied().unwrap_or(0);
                match kids.get(k) {
                    Some(&kid) => {
                        let n = &self.0[kid];
                        let link = if n.kids.is_empty() {
                            self.link(kid)
                        } else {
                            NONE
                        };
                        push(&mut out, (n.low, n.high), link, extra);
                    }
                    None => push(&mut out, ([BIG; 3], [-BIG; 3]), NONE, extra),
                }
            }
            for (k, &kid) in kids.iter().enumerate().rev() {
                if !self.0[kid].kids.is_empty() {
                    todo.push((kid, index, k as u32, waiting));
                }
            }
        }
        (out, deepest)
    }

    /// One 32-byte box per node in depth-first order, each with the index to
    /// continue from after a miss.
    pub fn skip(&self) -> Vec<u32> {
        let mut out = vec![];
        fn go(tree: &Tree, out: &mut Vec<u32>, at: usize) {
            let n = &tree.0[at];
            let base = out.len();
            let leaf = n.kids.is_empty();
            push(
                out,
                (n.low, n.high),
                if leaf { tree.link(at) } else { 0 },
                0,
            );
            for &kid in &n.kids {
                go(tree, out, kid);
            }
            out[base + 7] = (out.len() / 8) as u32;
        }
        go(self, &mut out, 0);
        out
    }
}

fn push(out: &mut Vec<u32>, (low, high): (V, V), link: u32, extra: u32) {
    out.extend(low.map(f32::to_bits));
    out.push(link);
    out.extend(high.map(f32::to_bits));
    out.push(extra);
}

/// One pass of an implicit wide tree.
#[derive(Clone, Copy)]
pub struct Level {
    pub first: u32,
    pub count: u32,
    pub input_first: u32,
    pub inputs: u32,
}

/// Levels of a tree whose nodes each hold `width` consecutive inputs.
pub fn levels(units: u32, width: u32) -> Vec<Level> {
    let mut out = vec![];
    let (mut inputs, mut input_first, mut first) = (units, 0, 0);
    loop {
        let count = inputs.div_ceil(width);
        out.push(Level {
            first,
            count,
            input_first,
            inputs,
        });
        (input_first, inputs, first) = (first, count, first + count);
        if count == 1 {
            return out;
        }
    }
}

/// Wide nodes over consecutive runs of sorted triangles, with the root last.
pub fn implicit(boxes: &[(V, V)], run: usize, width: usize) -> Vec<u32> {
    let mut inputs: Vec<((V, V), u32)> = boxes
        .chunks(run)
        .enumerate()
        .map(|(i, c)| {
            let link = LEAF | ((c.len() as u32 - 1) << 28) | (i * run) as u32;
            (c.iter().copied().reduce(union).unwrap(), link)
        })
        .collect();
    let mut out = vec![];
    for level in levels(inputs.len() as u32, width as u32) {
        let mut next = vec![];
        for (i, kids) in inputs.chunks(width).enumerate() {
            let parent = level.first + level.count + (i / width) as u32;
            for k in 0..width {
                let extra = [parent, (i % width) as u32].get(k).copied().unwrap_or(0);
                match kids.get(k) {
                    Some(&(b, link)) => push(&mut out, b, link, extra),
                    None => push(&mut out, ([BIG; 3], [-BIG; 3]), NONE, extra),
                }
            }
            let bounds = kids.iter().map(|k| k.0).reduce(union).unwrap();
            next.push((bounds, level.first + i as u32));
        }
        inputs = next;
    }
    out
}
