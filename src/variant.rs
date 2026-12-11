use minijinja::{Environment, Error, ErrorKind, Value, value::Kwargs};
use std::{
    collections::BTreeSet,
    sync::{Arc, Mutex},
};

use crate::types::Registry;

/// Type names accepted by `@variant`: registered scalars/vectors, then matrices.
pub fn type_names(registry: &Registry) -> Vec<String> {
    registry
        .ordered()
        .into_iter()
        .map(|t| t.name.to_owned())
        .chain(registry.matrices().into_iter().map(|m| m.name))
        .collect()
}

/// What sets one version of a family apart from the others: its spatial
/// dimension, its type, or both.
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct Variant {
    dim: Option<String>,
    ty: Option<String>,
}

impl Variant {
    /// Parses the text after `@variant `: `type=vec3f`, `dim=2d`, or both as
    /// `dim=2d type=f32`. `names` lists the type names `type=` may use.
    /// Returns an error for any other axis, a repeated or missing axis, an
    /// unregistered type, a dimension other than `1d`–`4d`, or `type` before
    /// `dim`.
    pub fn parse(text: &str, names: &[String]) -> Result<Self, String> {
        let expected = "expected @variant type=NAME, @variant dim=Nd, or @variant dim=Nd type=NAME";
        let (mut dim, mut ty) = (None, None);
        for item in text.split_whitespace() {
            match item.split_once('=') {
                Some(("dim", value)) if dim.is_none() && ty.is_none() => dim = Some(value),
                Some(("type", value)) if ty.is_none() => ty = Some(value),
                _ => return Err(expected.to_owned()),
            }
        }
        if dim.is_none() && ty.is_none() {
            return Err(expected.to_owned());
        }
        Self::new(dim, ty, names)
    }

    /// Builds a variant from a dimension, a type name, or both. `names` lists
    /// the type names allowed. Returns an error when both are `None`, for an
    /// unregistered type, or for a dimension other than `1d`–`4d`.
    pub fn new(dim: Option<&str>, ty: Option<&str>, names: &[String]) -> Result<Self, String> {
        if let Some(dim) = dim
            && !["1d", "2d", "3d", "4d"].contains(&dim)
        {
            return Err(format!(
                "unknown variant dimension {dim:?}; use 1d, 2d, 3d or 4d"
            ));
        }
        if let Some(ty) = ty
            && !names.iter().any(|name| name == ty)
        {
            return Err(format!("unknown variant type {ty:?}"));
        }
        if dim.is_none() && ty.is_none() {
            return Err("a variant needs a type, a dimension, or both".to_owned());
        }
        Ok(Self {
            dim: dim.map(str::to_owned),
            ty: ty.map(str::to_owned),
        })
    }

    /// The axes the variant is labelled along: `type`, `dim`, or `dim type`.
    pub fn axes(&self) -> &'static str {
        match (&self.dim, &self.ty) {
            (Some(_), Some(_)) => "dim type",
            (Some(_), None) => "dim",
            _ => "type",
        }
    }

    /// Each axis with its value, dimension first: for example `("dim", "2d")`
    /// then `("type", "f32")`.
    pub fn parts(&self) -> impl Iterator<Item = (&'static str, &str)> {
        let dim = self.dim.as_deref().map(|value| ("dim", value));
        let ty = self.ty.as_deref().map(|value| ("type", value));
        dim.into_iter().chain(ty)
    }

    /// The dimension, such as `2d`, when the variant has one.
    pub fn dim(&self) -> Option<&str> {
        self.dim.as_deref()
    }

    /// The type name, such as `vec3f`, when the variant has one.
    pub fn ty(&self) -> Option<&str> {
        self.ty.as_deref()
    }

    /// The values joined by a space, such as `vec3f`, `2d`, or `2d f32`.
    pub fn label(&self) -> String {
        self.parts()
            .map(|(_, value)| value)
            .collect::<Vec<_>>()
            .join(" ")
    }
}

/// Formats the variant as it appears after `@variant `, such as `dim=2d` or
/// `dim=2d type=f32`.
impl std::fmt::Display for Variant {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        let parts: Vec<_> = self
            .parts()
            .map(|(axis, value)| format!("{axis}={value}"))
            .collect();
        f.write_str(&parts.join(" "))
    }
}

/// Whether `name` starts with an ASCII letter or underscore and contains only
/// ASCII letters, digits, or underscores. Does not check WGSL reserved words.
pub fn identifier(name: &str) -> bool {
    let mut chars = name.chars();
    chars
        .next()
        .is_some_and(|c| c.is_ascii_alphabetic() || c == '_')
        && chars.all(|c| c.is_ascii_alphanumeric() || c == '_')
}

/// The family/type pairs `variant` has emitted since it was registered or
/// last cleared.
#[derive(Clone, Default)]
pub struct Seen(Arc<Mutex<BTreeSet<(String, String)>>>);

impl Seen {
    /// Forgets every pair, so the next render may repeat them. Call it before
    /// rendering each module: families are unique within a module only.
    pub fn clear(&self) {
        self.0.lock().unwrap().clear();
    }
}

/// Registers `variant(family, type=...)` and `variant(family, dim=...)` to
/// emit function documentation tags. For example,
/// `{{ variant("square", type="f32") }}` emits `@family square` and
/// `@variant type=f32` doc lines, and `{{ variant("grid_cell", dim="2d") }}`
/// emits `@variant dim=2d`. `type` also accepts a template type record; `dim`
/// takes `1d`, `2d`, `3d` or `4d`. Pass both when the versions differ along
/// both, as in `variant("Box", dim="2d", type="f32")`.
/// Invalid names and duplicate family/variant pairs fail rendering. Returns the
/// pairs seen so far; clear them between independent renders that repeat pairs.
pub fn register(env: &mut Environment<'_>, registry: &Registry) -> Seen {
    let names = type_names(registry);
    let seen = Seen::default();
    let pairs = seen.clone();
    env.add_function("variant", move |family: String, kwargs: Kwargs| {
        // Read the type as a registered name or the name of a type record.
        let ty: Option<Value> = kwargs.get("type")?;
        let dim: Option<String> = kwargs.get("dim")?;
        kwargs.assert_all_used()?;
        let ty = match ty {
            Some(ty) => Some(if let Some(name) = ty.as_str() {
                name.to_owned()
            } else {
                ty.get_attr("name")?
                    .as_str()
                    .ok_or_else(|| invalid("type must be a registered name or type record"))?
                    .to_owned()
            }),
            None => None,
        };
        if dim.is_none() && ty.is_none() {
            return Err(invalid("pass type=, dim=, or both"));
        }

        // Validate the family and variant, then reject a repeated pair.
        if !identifier(&family) {
            return Err(invalid("family must be an identifier"));
        }
        let variant = Variant::new(dim.as_deref(), ty.as_deref(), &names)
            .map_err(|message| invalid(&message))?;
        if !pairs
            .0
            .lock()
            .unwrap()
            .insert((family.clone(), variant.to_string()))
        {
            return Err(invalid(&format!("duplicate variant {family} {variant}")));
        }
        Ok(format!("/// @family {family}\n/// @variant {variant}"))
    });
    seen
}

fn invalid(message: &str) -> Error {
    Error::new(ErrorKind::InvalidOperation, format!("variant: {message}"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn accepts_records_names_and_matrices() {
        let registry: Registry = toml::from_str(include_str!("types.toml")).unwrap();
        let mut env = Environment::new();
        register(&mut env, &registry);
        let actual = env.render_str(
            "{{ variant('foo', type=t) }}\n{{ variant('foo', type='u32') }}\n{{ variant('foo', type=m) }}",
            minijinja::context! { t => registry.by_name()["f32"], m => &registry.matrices()[0] },
        ).unwrap();
        assert_eq!(
            actual,
            "/// @family foo\n/// @variant type=f32\n/// @family foo\n/// @variant type=u32\n/// @family foo\n/// @variant type=mat2x2f"
        );
    }

    #[test]
    fn emits_dimension_variants() {
        let registry: Registry = toml::from_str(include_str!("types.toml")).unwrap();
        let mut env = Environment::new();
        register(&mut env, &registry);
        let actual = env
            .render_str(
                "{{ variant('foo', dim=t.dim) }}\n{{ variant('foo', dim='4d') }}",
                minijinja::context! { t => registry.by_name()["vec3u"] },
            )
            .unwrap();
        assert_eq!(
            actual,
            "/// @family foo\n/// @variant dim=3d\n/// @family foo\n/// @variant dim=4d"
        );
    }

    #[test]
    fn emits_both_axes_with_the_dimension_first() {
        let registry: Registry = toml::from_str(include_str!("types.toml")).unwrap();
        let mut env = Environment::new();
        register(&mut env, &registry);
        let actual = env
            .render_str(
                "{{ variant('Box', type=t.scalar, dim=t.dim) }}",
                minijinja::context! { t => registry.by_name()["vec3i"] },
            )
            .unwrap();
        assert_eq!(actual, "/// @family Box\n/// @variant dim=3d type=i32");
    }

    #[test]
    fn parses_one_or_both_axes_and_rejects_other_shapes() {
        let names = vec!["f32".to_owned(), "vec2f".to_owned()];
        let both = Variant::parse("dim=2d type=f32", &names).unwrap();
        assert_eq!(both.axes(), "dim type");
        assert_eq!(both.label(), "2d f32");
        assert_eq!(both.to_string(), "dim=2d type=f32");
        let ty = Variant::parse("type=vec2f", &names).unwrap();
        assert_eq!(
            (ty.axes(), ty.dim(), ty.ty()),
            ("type", None, Some("vec2f"))
        );
        let dim = Variant::parse("dim=3d", &names).unwrap();
        assert_eq!((dim.axes(), dim.dim(), dim.ty()), ("dim", Some("3d"), None));
        for text in [
            "",
            "type=f32 dim=2d",
            "dim=2d dim=3d",
            "type=f32 type=vec2f",
            "dim=2d type=u32",
            "dim=2d lanes=2",
            "dim=2d,type=f32",
        ] {
            assert!(Variant::parse(text, &names).is_err(), "{text:?}");
        }
    }

    #[test]
    fn scalar_records_are_one_dimensional() {
        let registry: Registry = toml::from_str(include_str!("types.toml")).unwrap();
        let mut env = Environment::new();
        register(&mut env, &registry);
        let actual = env
            .render_str(
                "{{ variant('foo', dim=t.dim) }}",
                minijinja::context! { t => registry.by_name()["f32"] },
            )
            .unwrap();
        assert_eq!(actual, "/// @family foo\n/// @variant dim=1d");
    }

    #[test]
    fn rejects_invalid_metadata_and_duplicates() {
        let registry: Registry = toml::from_str(include_str!("types.toml")).unwrap();
        for source in [
            "{{ variant('foo', typo='u32') }}",
            "{{ variant('foo', type='vec8u') }}",
            "{{ variant('foo', type='u32', size=32) }}",
            "{{ variant('bad family', type='u32') }}",
            "{{ variant('foo') }}",
            "{{ variant('foo', dim='5d') }}",
            "{{ variant('foo', dim='vec2f') }}",
            "{{ variant('foo', dim='2d type=f32') }}",
            "{{ variant('foo', type='f32 dim=2d') }}",
            "{{ variant('foo', type='f32', dim='2d') }}{{ variant('foo', dim='2d', type='f32') }}",
            "{{ variant('foo', dim='2d') }}{{ variant('foo', dim='2d') }}",
            "{{ variant('foo', type='u32') }}{{ variant('foo', type='u32') }}",
        ] {
            let mut env = Environment::new();
            register(&mut env, &registry);
            assert!(env.render_str(source, ()).is_err(), "{source}");
        }
    }

    #[test]
    fn clearing_allows_a_later_render_to_repeat_pairs() {
        let registry: Registry = toml::from_str(include_str!("types.toml")).unwrap();
        let mut env = Environment::new();
        let seen = register(&mut env, &registry);
        let source = "{{ variant('foo', type='u32') }}";
        assert!(env.render_str(source, ()).is_ok());
        assert!(env.render_str(source, ()).is_err());
        seen.clear();
        assert!(env.render_str(source, ()).is_ok());
    }
}
