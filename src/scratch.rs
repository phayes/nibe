//! Scratch pool resource tags. These identify resources, not peak capacity.
use anyhow::{Result, ensure};
use minijinja::{Environment, Error, ErrorKind, value::Rest};
use wesl::Mangler;

pub const POOLS: [&str; 2] = ["bits", "atomic"];

/// Validates a nonempty list of distinct pool names.
pub fn validate(pools: &[String]) -> Result<()> {
    ensure!(!pools.is_empty(), "at least one scratch pool is required");
    for (index, pool) in pools.iter().enumerate() {
        ensure!(
            POOLS.contains(&pool.as_str()),
            "unknown scratch pool {pool}; expected bits or atomic"
        );
        ensure!(
            !pools[..index].contains(pool),
            "duplicate scratch pool {pool}"
        );
    }
    Ok(())
}

pub fn register(env: &mut Environment<'_>) {
    env.add_function("scratch", |pools: Rest<String>| {
        validate(&pools).map_err(|error| {
            Error::new(ErrorKind::InvalidOperation, format!("scratch: {error}"))
        })?;
        Ok(format!("/// @scratch {}", pools.join(" ")))
    });
}

pub fn parse_tag(value: &str) -> Result<Vec<String>> {
    let pools: Vec<_> = value.split_whitespace().map(str::to_owned).collect();
    validate(&pools)?;
    Ok(pools)
}

/// Resource identity only: capacity depends on overlapping allocation lifetimes.
pub fn sentence(pools: &[String]) -> String {
    let resources: Vec<_> = pools
        .iter()
        .map(|pool| match pool.as_str() {
            "bits" => "ordinary (`SCRATCH_SIZE`)",
            "atomic" => "atomic (`ATOMIC_SCRATCH_SIZE`)",
            _ => panic!("validated scratch pool"),
        })
        .collect();
    format!(
        "**Workgroup scratch:** {} buffer in `nibe_gpu::workgroup::scratch`. Capacities are in 4-byte words; see the function's free-capacity requirement.",
        resources.join(" and ")
    )
}

/// Recognizes storage and allocation state, including functions that only reserve space.
pub fn linked_pool(name: &str) -> Option<String> {
    let module = "nibe_gpu::workgroup::scratch".parse().ok()?;
    [
        ("scratch", "bits"),
        ("scratch_arena", "bits"),
        ("atomic_scratch", "atomic"),
        ("atomic_scratch_arena", "atomic"),
    ]
    .iter()
    .find_map(|(global, pool)| {
        (wesl::mangler::EscapeMangler.mangle(&module, global) == name).then(|| (*pool).to_owned())
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn emits_and_parses_pool_resources() {
        let mut env = Environment::new();
        register(&mut env);
        assert_eq!(
            env.render_str("{{ scratch('bits', 'atomic') }}", ())
                .unwrap(),
            "/// @scratch bits atomic"
        );
        assert_eq!(parse_tag("atomic bits").unwrap(), ["atomic", "bits"]);
        for value in ["", "1a", "unknown", "bits bits", "bits,atomic"] {
            assert!(parse_tag(value).is_err(), "{value}");
        }
        for source in [
            "{{ scratch() }}",
            "{{ scratch('bits', 'bits') }}",
            "{{ scratch('1a') }}",
        ] {
            assert!(env.render_str(source, ()).is_err(), "{source}");
        }
    }

    #[test]
    fn recognizes_storage_and_allocator_but_not_other_modules() {
        let module = "nibe_gpu::workgroup::scratch".parse().unwrap();
        for (global, expected) in [
            ("scratch", "bits"),
            ("scratch_arena", "bits"),
            ("atomic_scratch", "atomic"),
            ("atomic_scratch_arena", "atomic"),
        ] {
            let name = wesl::mangler::EscapeMangler.mangle(&module, global);
            assert_eq!(linked_pool(&name).as_deref(), Some(expected));
        }
        let other = "nibe_gpu::other".parse().unwrap();
        assert_eq!(
            linked_pool(&wesl::mangler::EscapeMangler.mangle(&other, "scratch")),
            None
        );
        assert_eq!(linked_pool("scratch"), None);
    }
}
