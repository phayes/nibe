use anyhow::{Context, Result, ensure};
use serde::{Deserialize, Serialize};
use std::{collections::BTreeMap, fs, path::Path};

/// Numeric and sampled texture types available to shader templates.
///
/// Load the registry before registering template helpers or looking up types:
///
/// ```no_run
/// use crate::types::Registry;
/// use std::path::Path;
///
/// # fn main() -> anyhow::Result<()> {
/// let registry = Registry::load(Path::new("src/types.toml"))?;
/// let types = registry.by_name();
/// assert_eq!(types["vec3f"].properties.lanes, 3);
/// # Ok(())
/// # }
/// ```
#[derive(Clone, Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct Registry {
    /// Type properties keyed by their WGSL names, such as `f32` or `vec3u`.
    pub types: BTreeMap<String, ShaderType>,
    matrices: MatrixShapes,
    textures: TextureShapes,
}

#[derive(Clone, Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
struct MatrixShapes {
    columns: Vec<u8>,
    column_types: Vec<String>,
}

#[derive(Clone, Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
struct TextureShapes {
    dimensions: Vec<u8>,
    sample_types: Vec<String>,
}

/// WGSL spelling, numeric properties, and identity expressions for one type.
#[derive(Clone, Debug, Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub struct ShaderType {
    /// WGSL type spelling, such as `f32` or `vec3u`.
    pub wgsl: String,
    /// Floating-point or integer components.
    pub kind: Kind,
    /// Bit width of one component; currently 32.
    pub bits: u8,
    /// Component count: 1 for scalars, 2–4 for vectors.
    pub lanes: u8,
    /// Whether components can represent negative values.
    pub signed: bool,
    /// Vector component type name, or `None` for a scalar.
    pub scalar: Option<String>,
    /// WGSL expression with every component equal to zero.
    pub zero: String,
    /// WGSL expression with every component equal to one.
    pub one: String,
}

/// Numeric category used to select types in templates.
#[derive(Clone, Debug, PartialEq, Deserialize, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Kind {
    /// Floating-point components.
    Float,
    /// Signed or unsigned integer components.
    Integer,
}

/// A registered type with the extra fields available to templates.
///
/// Use `literal(t, t.min)` or `literal(t, t.max)` for integer bounds in WGSL.
/// Float records omit those fields, so reading them in a template is an error.
#[derive(Clone, Serialize)]
pub struct NamedType<'a> {
    /// Registered name, also used in generated function suffixes.
    pub name: &'a str,
    /// Result type of componentwise comparison: `bool` or `vecN<bool>`.
    pub mask: String,
    /// Smallest integer component value; absent for floats.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub min: Option<i64>,
    /// Largest integer component value; absent for floats.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub max: Option<i64>,
    /// Dimension suffix for the component count: `1d` for a scalar, `2d`–`4d`
    /// for vectors.
    pub dim: String,
    /// Type properties, exposed as fields of this record in templates.
    #[serde(flatten)]
    pub properties: &'a ShaderType,
}

/// An `f32` matrix type as templates see it, such as `mat2x3f`.
#[derive(Serialize)]
pub struct MatrixType<'a> {
    /// The WGSL name, such as `mat2x3f`. Same as `wgsl`.
    pub name: String,
    /// WGSL type spelling, such as `mat2x3f`.
    pub wgsl: String,
    /// Number of column vectors (2–4).
    pub columns: u8,
    /// Number of components per column (2–4).
    pub rows: u8,
    /// The registered vector type of one column, such as `vec3f` for `mat2x3f`.
    pub column: NamedType<'a>,
}

/// A sampled texture and the numeric types used to address and read it.
#[derive(Serialize)]
pub struct SampledTexture<'a> {
    /// WGSL handle type, such as `texture_2d<f32>`.
    pub wgsl: String,
    /// Spatial dimension suffix, `2d` or `3d`.
    pub dim: String,
    /// Signed texel coordinates, including offsets beyond the edges.
    pub coord: NamedType<'a>,
    /// Unsigned dimensions returned by `textureDimensions`.
    pub size: NamedType<'a>,
    /// Sampled component type after format conversion.
    pub scalar: NamedType<'a>,
    /// Four-component result of `textureLoad`.
    pub texel: NamedType<'a>,
}

fn validate_list<T: PartialEq + std::fmt::Debug>(field: &str, items: &[T]) -> Result<()> {
    ensure!(!items.is_empty(), "{field} must not be empty");
    for (i, item) in items.iter().enumerate() {
        ensure!(!items[..i].contains(item), "duplicate {item:?} in {field}");
    }
    Ok(())
}

impl Registry {
    /// Reads a TOML registry, rejecting unknown fields and unsupported or
    /// inconsistent type definitions. Returns an error if the file cannot be read.
    pub fn load(path: &Path) -> Result<Self> {
        let source =
            fs::read_to_string(path).with_context(|| format!("cannot read {}", path.display()))?;
        let registry: Self = toml::from_str(&source).context("invalid type registry")?;
        registry.validate()?;
        Ok(registry)
    }

    fn validate(&self) -> Result<()> {
        ensure!(!self.types.is_empty(), "type registry must not be empty");
        for (name, ty) in &self.types {
            ensure!(
                ty.bits == 32 && (1..=4).contains(&ty.lanes),
                "unsupported width or lane count for {name}"
            );
            let scalar = ty.scalar.as_deref().unwrap_or(name);
            let (kind, signed, suffix, zero, one) = match scalar {
                "f32" => (Kind::Float, true, "f", "0.0", "1.0"),
                "i32" => (Kind::Integer, true, "i", "0i", "1i"),
                "u32" => (Kind::Integer, false, "u", "0u", "1u"),
                _ => anyhow::bail!("unsupported scalar {scalar} for {name}"),
            };
            ensure!(
                ty.kind == kind && ty.signed == signed,
                "inconsistent numeric properties for {name}"
            );
            let (expected, zero, one) = if ty.lanes == 1 {
                ensure!(
                    ty.scalar.is_none(),
                    "scalar {name} cannot reference another scalar"
                );
                (scalar.to_owned(), zero.to_owned(), one.to_owned())
            } else {
                let base = self
                    .types
                    .get(scalar)
                    .with_context(|| format!("missing scalar {scalar} for {name}"))?;
                ensure!(base.lanes == 1, "{name} must reference a scalar");
                let vector = format!("vec{}{suffix}", ty.lanes);
                (
                    vector.clone(),
                    format!("{vector}({zero})"),
                    format!("{vector}({one})"),
                )
            };
            ensure!(
                name == &expected && ty.wgsl == expected,
                "invalid type name or WGSL spelling for {name}"
            );
            ensure!(
                ty.zero == zero && ty.one == one,
                "invalid identity literals for {name}"
            );
        }
        self.validate_shapes()
    }

    fn validate_shapes(&self) -> Result<()> {
        validate_list("matrices.columns", &self.matrices.columns)?;
        validate_list("matrices.column_types", &self.matrices.column_types)?;
        for &columns in &self.matrices.columns {
            ensure!(
                (2..=4).contains(&columns),
                "unsupported matrix column count {columns}"
            );
        }
        for name in &self.matrices.column_types {
            ensure!(
                self.types
                    .get(name)
                    .is_some_and(|ty| ty.scalar.as_deref() == Some("f32")),
                "matrix column {name} must be a registered f32 vector"
            );
        }
        validate_list("textures.dimensions", &self.textures.dimensions)?;
        validate_list("textures.sample_types", &self.textures.sample_types)?;
        for &dim in &self.textures.dimensions {
            ensure!(matches!(dim, 2 | 3), "unsupported texture dimension {dim}");
            for name in [format!("vec{dim}i"), format!("vec{dim}u")] {
                ensure!(
                    self.types.contains_key(&name),
                    "missing texture coordinate type {name}"
                );
            }
        }
        for name in &self.textures.sample_types {
            ensure!(
                self.types.get(name).is_some_and(|ty| ty.lanes == 1),
                "texture sample type {name} must be a registered scalar"
            );
            ensure!(
                self.texel_type(name).is_some(),
                "missing four-component texture result for {name}"
            );
        }
        Ok(())
    }

    fn texel_type(&self, scalar: &str) -> Option<&str> {
        self.types.iter().find_map(|(name, ty)| {
            (ty.lanes == 4 && ty.scalar.as_deref() == Some(scalar)).then_some(name.as_str())
        })
    }

    /// Registered matrix shapes in column count, then row count order.
    pub fn matrices(&self) -> Vec<MatrixType<'_>> {
        let types = self.by_name();
        let mut matrices = Vec::new();
        for &columns in &self.matrices.columns {
            for column_type in &self.matrices.column_types {
                let column = &types[column_type.as_str()];
                let rows = column.properties.lanes;
                let name = format!("mat{columns}x{rows}f");
                matrices.push(MatrixType {
                    wgsl: name.clone(),
                    name,
                    columns,
                    rows,
                    column: column.clone(),
                });
            }
        }
        matrices.sort_by_key(|m| (m.columns, m.rows));
        matrices
    }

    /// Sampled textures in dimension, then component type order.
    pub fn sampled_textures(&self) -> Vec<SampledTexture<'_>> {
        let types = self.by_name();
        let mut textures = Vec::new();
        for &dim in &self.textures.dimensions {
            for scalar in &self.textures.sample_types {
                let texel = self.texel_type(scalar).expect("validated texture result");
                textures.push(SampledTexture {
                    wgsl: format!("texture_{dim}d<{scalar}>"),
                    dim: format!("{dim}d"),
                    coord: types[format!("vec{dim}i").as_str()].clone(),
                    size: types[format!("vec{dim}u").as_str()].clone(),
                    scalar: types[scalar.as_str()].clone(),
                    texel: types[texel].clone(),
                });
            }
        }
        textures.sort_by_key(|t| (t.coord.properties.lanes, t.scalar.name));
        textures
    }

    /// The same records as [`Registry::ordered`], keyed by type name.
    pub fn by_name(&self) -> BTreeMap<&str, NamedType<'_>> {
        self.ordered().into_iter().map(|t| (t.name, t)).collect()
    }

    /// Type records in name order, ready to pass to templates.
    pub fn ordered(&self) -> Vec<NamedType<'_>> {
        self.types
            .iter()
            .map(|(name, properties)| {
                // Integer range of one component, from its width and signedness.
                let bits = u32::from(properties.bits);
                let (min, max) = match (&properties.kind, properties.signed) {
                    (Kind::Integer, true) => {
                        (Some(-(1i64 << (bits - 1))), Some((1i64 << (bits - 1)) - 1))
                    }
                    (Kind::Integer, false) => (Some(0), Some((1i64 << bits) - 1)),
                    (Kind::Float, _) => (None, None),
                };
                NamedType {
                    name,
                    mask: match properties.lanes {
                        1 => "bool".to_owned(),
                        lanes => format!("vec{lanes}<bool>"),
                    },
                    min,
                    max,
                    dim: format!("{}d", properties.lanes),
                    properties,
                }
            })
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use minijinja::Environment;

    fn registry() -> Registry {
        toml::from_str(include_str!("types.toml")).unwrap()
    }

    #[test]
    fn reduced_matrix_registry_controls_literals_and_variants() {
        let mut registry = registry();
        registry.matrices.columns = vec![2];
        registry.matrices.column_types = vec!["vec3f".into()];
        registry.validate().unwrap();
        let matrices = registry.matrices();
        assert_eq!(matrices.len(), 1);
        assert_eq!(matrices[0].name, "mat2x3f");

        let mut env = Environment::new();
        crate::variant::register(&mut env, &registry);
        crate::literal::register(&mut env, &registry);
        for expression in [
            "{{ literal('mat3x2f', [[1,2], [3,4], [5,6]]) }}",
            "{{ variant('example', type='mat3x2f') }}",
        ] {
            assert!(env.render_str(expression, ()).is_err(), "{expression}");
        }
    }

    #[test]
    fn texture_coordinates_and_results_follow_the_selected_shapes() {
        let mut registry = registry();
        registry.textures.dimensions = vec![3, 2];
        registry.textures.sample_types = vec!["u32".into(), "f32".into()];
        registry.validate().unwrap();
        let textures = registry.sampled_textures();
        let actual: Vec<_> = textures
            .iter()
            .map(|t| (t.wgsl.as_str(), t.coord.name, t.size.name, t.texel.name))
            .collect();
        assert_eq!(
            actual,
            [
                ("texture_2d<f32>", "vec2i", "vec2u", "vec4f"),
                ("texture_2d<u32>", "vec2i", "vec2u", "vec4u"),
                ("texture_3d<f32>", "vec3i", "vec3u", "vec4f"),
                ("texture_3d<u32>", "vec3i", "vec3u", "vec4u"),
            ]
        );
    }

    #[test]
    fn rejects_invalid_shapes_and_missing_references() {
        let cases: &[fn(&mut Registry)] = &[
            |r| r.matrices.columns.push(5),
            |r| r.matrices.column_types.push("vec3i".into()),
            |r| r.matrices.columns.push(2),
            |r| r.textures.dimensions.push(1),
            |r| r.textures.sample_types.push("vec2f".into()),
            |r| r.textures.sample_types.push("i32".into()),
            |r| r.textures.dimensions.clear(),
        ];
        for (i, change) in cases.iter().enumerate() {
            let mut r = registry();
            change(&mut r);
            assert!(r.validate().is_err(), "case {i}");
        }
        for name in ["vec2f", "vec2i", "vec3u", "vec4i"] {
            let mut r = registry();
            r.types.remove(name);
            assert!(r.validate().is_err(), "missing {name}");
        }
    }
}
