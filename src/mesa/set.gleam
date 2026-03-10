/// Set tables — one value per key.
///
/// Set tables store unique key-value pairs. Inserting a key that already
/// exists overwrites the previous value. This is the most common table type.
///
/// All operations use Mnesia's "dirty" mode by default (fast, no transaction
/// overhead). For ACID guarantees, wrap operations in `mesa.transaction()`.
import mesa.{type MesaError, type StorageMode, type TableInfo}

/// An opaque handle to a Mnesia set table.
pub opaque type Table(k, v) {
  Table(name: TableName)
}

type TableName

// --- Lifecycle ---

/// Create a new set table with the given storage mode.
///
/// The table name must be unique across all Mnesia tables on this node.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(users) = set.create("users", mesa.RamCopies)
/// ```
pub fn create(
  name: String,
  storage: StorageMode,
) -> Result(Table(k, v), MesaError) {
  case ffi_create(name, storage) {
    Ok(ref) -> Ok(Table(name: ref))
    Error(e) -> Error(e)
  }
}

@external(erlang, "mesa_ffi", "create_set")
fn ffi_create(
  name: String,
  storage: StorageMode,
) -> Result(TableName, MesaError)

/// Delete a table and all its data.
///
/// **Warning**: This permanently destroys the table and its contents.
pub fn delete(table: Table(k, v)) -> Result(Nil, MesaError) {
  ffi_delete(table.name)
}

@external(erlang, "mesa_ffi", "delete_table")
fn ffi_delete(name: TableName) -> Result(Nil, MesaError)

/// Use a table within a callback, deleting it when done.
///
/// The table is created before the callback and deleted after it returns,
/// even if the callback fails.
///
/// ## Examples
///
/// ```gleam
/// use table <- set.with_table("temp", mesa.RamCopies)
/// set.insert(table, "key", "value")
/// ```
pub fn with_table(
  name: String,
  storage: StorageMode,
  fun: fn(Table(k, v)) -> Result(a, MesaError),
) -> Result(a, MesaError) {
  case create(name, storage) {
    Ok(table) -> {
      let result = fun(table)
      let _ = delete(table)
      result
    }
    Error(e) -> Error(e)
  }
}

// --- Write Operations ---

/// Insert a key-value pair. Overwrites if the key exists.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = set.insert(users, "alice", 42)
/// ```
pub fn insert(
  into table: Table(k, v),
  key key: k,
  value value: v,
) -> Result(Nil, MesaError) {
  ffi_insert(table.name, #(key, value))
}

@external(erlang, "mesa_ffi", "dirty_insert")
fn ffi_insert(name: TableName, object: #(k, v)) -> Result(Nil, MesaError)

/// Insert multiple key-value pairs at once.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = set.insert_list(into: users, entries: [
///   #("alice", 42),
///   #("bob", 99),
/// ])
/// ```
pub fn insert_list(
  into table: Table(k, v),
  entries entries: List(#(k, v)),
) -> Result(Nil, MesaError) {
  ffi_insert_list(table.name, entries)
}

@external(erlang, "mesa_ffi", "dirty_insert_list")
fn ffi_insert_list(
  name: TableName,
  objects: List(#(k, v)),
) -> Result(Nil, MesaError)

/// Insert only if the key does not already exist.
///
/// Returns `Error(KeyAlreadyPresent)` if the key is taken.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = set.insert_new(users, "alice", 42)
/// let assert Error(mesa.KeyAlreadyPresent) = set.insert_new(users, "alice", 99)
/// ```
pub fn insert_new(
  into table: Table(k, v),
  key key: k,
  value value: v,
) -> Result(Nil, MesaError) {
  ffi_insert_new(table.name, key, value)
}

@external(erlang, "mesa_ffi", "dirty_insert_new")
fn ffi_insert_new(name: TableName, key: k, value: v) -> Result(Nil, MesaError)

// --- Read Operations ---

/// Look up the value for a key.
///
/// Returns `Error(NotFound)` if the key does not exist.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(42) = set.lookup(from: users, key: "alice")
/// let assert Error(mesa.NotFound) = set.lookup(from: users, key: "nobody")
/// ```
pub fn lookup(from table: Table(k, v), key key: k) -> Result(v, MesaError) {
  ffi_lookup(table.name, key)
}

@external(erlang, "mesa_ffi", "dirty_lookup_set")
fn ffi_lookup(name: TableName, key: k) -> Result(v, MesaError)

/// Check if a key exists in the table.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(True) = set.member(of: users, key: "alice")
/// let assert Ok(False) = set.member(of: users, key: "nobody")
/// ```
pub fn member(of table: Table(k, v), key key: k) -> Result(Bool, MesaError) {
  ffi_member(table.name, key)
}

@external(erlang, "mesa_ffi", "dirty_member")
fn ffi_member(name: TableName, key: k) -> Result(Bool, MesaError)

/// Get all entries as a list of key-value tuples.
///
/// **Warning**: This loads the entire table into memory.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(entries) = set.to_list(from: users)
/// // entries == [#("alice", 42), #("bob", 99)]
/// ```
pub fn to_list(from table: Table(k, v)) -> Result(List(#(k, v)), MesaError) {
  ffi_to_list(table.name)
}

@external(erlang, "mesa_ffi", "dirty_to_list")
fn ffi_to_list(name: TableName) -> Result(List(#(k, v)), MesaError)

/// Fold over all entries in the table.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(total) = set.fold(over: users, from: 0, with: fn(sum, _key, age) {
///   sum + age
/// })
/// ```
pub fn fold(
  over table: Table(k, v),
  from initial: acc,
  with fun: fn(acc, k, v) -> acc,
) -> Result(acc, MesaError) {
  ffi_fold(table.name, initial, fun)
}

@external(erlang, "mesa_ffi", "dirty_fold")
fn ffi_fold(
  name: TableName,
  initial: acc,
  fun: fn(acc, k, v) -> acc,
) -> Result(acc, MesaError)

/// Get the number of entries in the table.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(2) = set.size(of: users)
/// ```
pub fn size(of table: Table(k, v)) -> Result(Int, MesaError) {
  ffi_size(table.name)
}

@external(erlang, "mesa_ffi", "dirty_size")
fn ffi_size(name: TableName) -> Result(Int, MesaError)

// --- Delete Operations ---

/// Delete all values for a key.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = set.delete_key(from: users, key: "alice")
/// ```
pub fn delete_key(from table: Table(k, v), key key: k) -> Result(Nil, MesaError) {
  ffi_delete_key(table.name, key)
}

@external(erlang, "mesa_ffi", "dirty_delete_key")
fn ffi_delete_key(name: TableName, key: k) -> Result(Nil, MesaError)

/// Delete a specific key-value pair.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = set.delete_object(from: users, key: "alice", value: 42)
/// ```
pub fn delete_object(
  from table: Table(k, v),
  key key: k,
  value value: v,
) -> Result(Nil, MesaError) {
  ffi_delete_object(table.name, key, value)
}

@external(erlang, "mesa_ffi", "dirty_delete_object")
fn ffi_delete_object(
  name: TableName,
  key: k,
  value: v,
) -> Result(Nil, MesaError)

/// Delete all entries in the table.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = set.delete_all(from: users)
/// ```
pub fn delete_all(from table: Table(k, v)) -> Result(Nil, MesaError) {
  ffi_delete_all(table.name)
}

@external(erlang, "mesa_ffi", "dirty_delete_all")
fn ffi_delete_all(name: TableName) -> Result(Nil, MesaError)

// --- Counter ---

/// Atomically increment an integer value by the given amount.
///
/// If the key does not exist, it is created with the increment as
/// the initial value. Returns the new value.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = set.insert(stats, "views", 0)
/// let assert Ok(1) = set.update_counter(stats, "views", 1)
/// let assert Ok(11) = set.update_counter(stats, "views", 10)
/// ```
pub fn update_counter(
  in table: Table(k, Int),
  key key: k,
  increment amount: Int,
) -> Result(Int, MesaError) {
  ffi_update_counter(table.name, key, amount)
}

@external(erlang, "mesa_ffi", "dirty_update_counter")
fn ffi_update_counter(
  name: TableName,
  key: k,
  amount: Int,
) -> Result(Int, MesaError)

// --- Info ---

/// Get metadata about the table.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(info) = set.info(users)
/// // info.size == 2
/// ```
pub fn info(table: Table(k, v)) -> Result(TableInfo, MesaError) {
  ffi_info(table.name)
}

@external(erlang, "mesa_ffi", "table_info")
fn ffi_info(name: TableName) -> Result(TableInfo, MesaError)
