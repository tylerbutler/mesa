import mesa

/// Start Mnesia, cleaning up any prior state.
/// Call at the start of each test.
pub fn setup() {
  let assert Ok(Nil) = mesa.start()
  Nil
}

/// Stop Mnesia. Call at the end of each test.
pub fn teardown() {
  let assert Ok(Nil) = mesa.stop()
  Nil
}

/// Clean up the Mnesia directory from disk.
/// Call after delete_schema in schema tests to remove leftover files.
@external(erlang, "mesa_ffi", "cleanup_mnesia_dir")
pub fn cleanup_mnesia_dir() -> Result(Nil, mesa.MesaError)
