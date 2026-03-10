/// Type-safe Gleam wrapper for Erlang
/// [Mnesia](https://www.erlang.org/doc/apps/mnesia/mnesia.html),
/// the built-in distributed database.
///
/// This module provides shared error types, storage configuration,
/// and lifecycle management. Table operations are in `mesa/set`
/// and `mesa/bag`.
/// Errors that can occur during Mnesia operations.
pub type MesaError {
  /// Key was not found in the table.
  NotFound
  /// Key already exists (from `insert_new`).
  KeyAlreadyPresent
  /// Table already exists (from `create`).
  TableAlreadyExists
  /// Table does not exist.
  TableDoesNotExist
  /// Mnesia is not running. Call `mesa.start()` first.
  NotStarted
  /// Transaction was aborted.
  TransactionAborted(String)
  /// Schema-related error.
  SchemaError(String)
  /// Catch-all for unexpected Erlang-level errors.
  ErlangError(String)
}

/// How table data is stored on a node.
pub type StorageMode {
  /// In-memory only. Fast, but data is lost on restart.
  RamCopies
  /// In-memory with write-ahead log on disk. Fast reads, survives restarts.
  DiscCopies
  /// On-disk only (like DETS). Slower reads, smaller memory footprint.
  DiscOnlyCopies
}

/// Metadata about a Mnesia table.
pub type TableInfo {
  TableInfo(size: Int, storage_mode: StorageMode, memory_words: Int)
}

/// Start Mnesia on the local node.
///
/// Must be called before any table operations. Safe to call multiple times.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = mesa.start()
/// ```
@external(erlang, "mesa_ffi", "start")
pub fn start() -> Result(Nil, MesaError)

/// Stop Mnesia on the local node.
///
/// All tables become inaccessible until `start()` is called again.
@external(erlang, "mesa_ffi", "stop")
pub fn stop() -> Result(Nil, MesaError)

/// Create the Mnesia schema on disk for the local node.
///
/// This enables `DiscCopies` and `DiscOnlyCopies` storage modes.
/// Must be called **before** `start()` and only once per node.
/// If a schema already exists, this is a no-op.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = mesa.create_schema()
/// let assert Ok(Nil) = mesa.start()
/// ```
@external(erlang, "mesa_ffi", "create_schema")
pub fn create_schema() -> Result(Nil, MesaError)

/// Delete the Mnesia schema from disk for the local node.
///
/// **Warning**: This destroys all disc-based table data.
/// Mnesia must be stopped first.
@external(erlang, "mesa_ffi", "delete_schema")
pub fn delete_schema() -> Result(Nil, MesaError)

/// Run a function inside a Mnesia transaction.
///
/// If the function succeeds, the transaction is committed atomically.
/// If it raises or returns an error, the transaction is aborted and
/// all changes are rolled back.
///
/// ## Examples
///
/// ```gleam
/// use <- mesa.transaction()
/// set.tx_insert(users, "alice", 42)
/// set.tx_insert(users, "bob", 99)
/// ```
@external(erlang, "mesa_ffi", "do_transaction")
pub fn transaction(fun: fn() -> a) -> Result(a, MesaError)

/// Wait for a list of tables to become available.
///
/// Useful after a restart with disc-based tables. `timeout` is in milliseconds.
@external(erlang, "mesa_ffi", "wait_for_tables")
pub fn wait_for_tables(
  tables: List(String),
  timeout: Int,
) -> Result(Nil, MesaError)
