# GPU test follow-ups

- Give [GPU readback](../../../tests/common/mod.rs) a configurable timeout.
  Record the adapter, backend and test case on failure. Consider process
  isolation for tests that can hang a driver.
- Compare runtime inputs with constant inputs when investigating
  compiler-dependent numerical failures. Supply runtime values through
  [test buffers](../../contributing/testing.md).
- Check representative consumer shaders through both Rust and JavaScript
  WESL linkers on multiple backends.
