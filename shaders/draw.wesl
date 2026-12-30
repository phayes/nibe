// Generated from src/shaders/draw.wesl.j2. Do not edit.
//! Draw antialiased 2D graphics from formulas, without textures:
//!
//! - [Coverage](#module-drawcoverage): exactly how much of a pixel an edge, a
//!   line, a box or a polygon covers.
//! - [Stroke](#module-drawstroke): thick lines from 3D segments, and the
//!   corners where two segments of a path meet.
//! - [Pattern](#module-drawpattern): stripes, dashes, grid lines and
//!   checkerboards that fade smoothly in the distance.
//! - [Gradient](#module-drawgradient): the position of a point along a radial
//!   gradient between two circles, with short recipes for linear and conic ones.
//!
//! For other shapes, such as circles, rounded boxes, arcs and regular
//! polygons, take a signed distance from `sdf::primitives`, combine it with others
//! through `sdf::operators`, and turn it into coverage with `sdf::draw`.
//!
//! To combine a shape's colour with what is behind it, use `colour::blend`.
