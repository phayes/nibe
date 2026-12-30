// Generated from src/shaders/draw.wesl.j2. Do not edit.
//! Draw smooth-edged 2D shapes and patterns without textures.
//!
//! - [Coverage](#module-drawcoverage) measures the exact fraction of a pixel
//!   covered by an edge, line, box or polygon.
//! - [Stroke](#module-drawstroke) builds thick lines from 3D segments and
//!   joins neighbouring segments at corners.
//! - [Pattern](#module-drawpattern) draws stripes, dashes, grids and
//!   checkerboards that fade smoothly with distance.
//! - [Gradient](#module-drawgradient) finds a point's position along a radial
//!   gradient between two circles. It also shows how to draw linear and conic
//!   gradients.
//!
//! For circles, rounded boxes, arcs and regular polygons, use
//! `sdf::primitives` to find the signed distance to each shape. Combine shapes
//! with `sdf::operators` and turn the distance into pixel coverage with
//! `sdf::draw`.
//!
//! To combine a shape's colour with what is behind it, use `colour::blend`.
