/// Bag tables — multiple values per key.
///
/// Bag tables allow multiple distinct values for the same key.
/// Inserting a duplicate key-value pair is a no-op (the pair already exists).
/// Use `duplicate_bag` if you need to store duplicate pairs.
///
/// All operations use Mnesia's "dirty" mode by default (fast, no transaction
/// overhead). For ACID guarantees, wrap operations in `mesa.transaction()`.
import mesa.{type MesaError, type StorageMode, type TableInfo}

/// An opaque handle to a Mnesia bag table.
pub opaque type Table(k, v) {
  Table(name: TableName)
}

type TableName

// --- Lifecycle ---

/// Create a new bag table with the given storage mode.
///
/// The table name must be unique across all Mnesia tables on this node.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(tags) = bag.create("tags", mesa.RamCopies)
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

@external(erlang, "mesa_ffi", "create_bag")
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
/// use table <- bag.with_table("temp_tags", mesa.RamCopies)
/// bag.insert(table, "color", "red")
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

/// Insert a key-value pair. Duplicate key-value pairs are ignored.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = bag.insert(tags, "color", "red")
/// let assert Ok(Nil) = bag.insert(tags, "color", "blue")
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
/// let assert Ok(Nil) = bag.insert_list(into: tags, entries: [
///   #("color", "red"),
///   #("color", "blue"),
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

// --- Read Operations ---

/// Look up all values for a key.
///
/// Returns an empty list if the key does not exist.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(colors) = bag.lookup(from: tags, key: "color")
/// // colors == ["red", "blue"]
/// ```
pub fn lookup(from table: Table(k, v), key key: k) -> Result(List(v), MesaError) {
  ffi_lookup(table.name, key)
}

@external(erlang, "mesa_ffi", "dirty_lookup_bag")
fn ffi_lookup(name: TableName, key: k) -> Result(List(v), MesaError)

/// Check if a key exists in the table.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(True) = bag.member(of: tags, key: "color")
/// let assert Ok(False) = bag.member(of: tags, key: "shape")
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
/// let assert Ok(entries) = bag.to_list(from: tags)
/// // entries == [#("color", "red"), #("color", "blue")]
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
/// let assert Ok(all_values) = bag.fold(over: tags, from: [], with: fn(acc, _key, val) {
///   [val, ..acc]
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
/// let assert Ok(2) = bag.size(of: tags)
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
/// let assert Ok(Nil) = bag.delete_key(from: tags, key: "color")
/// ```
pub fn delete_key(from table: Table(k, v), key key: k) -> Result(Nil, MesaError) {
  ffi_delete_key(table.name, key)
}

@external(erlang, "mesa_ffi", "dirty_delete_key")
fn ffi_delete_key(name: TableName, key: k) -> Result(Nil, MesaError)

/// Delete a specific key-value pair, keeping other values for the same key.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(Nil) = bag.delete_object(from: tags, key: "color", value: "red")
/// // "blue" is still present for key "color"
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
/// let assert Ok(Nil) = bag.delete_all(from: tags)
/// ```
pub fn delete_all(from table: Table(k, v)) -> Result(Nil, MesaError) {
  ffi_delete_all(table.name)
}

@external(erlang, "mesa_ffi", "dirty_delete_all")
fn ffi_delete_all(name: TableName) -> Result(Nil, MesaError)

// --- Info ---

/// Get metadata about the table.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(info) = bag.info(tags)
/// ```
pub fn info(table: Table(k, v)) -> Result(TableInfo, MesaError) {
  ffi_info(table.name)
}

@external(erlang, "mesa_ffi", "table_info")
fn ffi_info(name: TableName) -> Result(TableInfo, MesaError)
