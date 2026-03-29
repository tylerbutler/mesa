# mesa

[![Package Version](https://img.shields.io/hexpm/v/mesa)](https://hex.pm/packages/mesa)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/mesa/)

Type-safe Gleam wrapper for Erlang [Mnesia](https://www.erlang.org/doc/apps/mnesia/mnesia.html), the built-in distributed database.

Mnesia provides persistent, replicated key-value storage with transactions. It's built into OTP — no external database or dependency is needed.

## When to use Mnesia

| Approach | Persistence | Transactions | Distribution |
|----------|------------|--------------|-------------|
| ETS | No | No | No |
| DETS | Yes | No | No |
| **Mnesia** | **Configurable** | **Yes** | **Yes** |
| SQLite/Postgres | Yes | Yes | External |

Mnesia fills the gap between simple key-value storage (ETS/DETS) and a full external database.

## Installation

```sh
gleam add mesa
```

## Quick Start

```gleam
import mesa
import mesa/set

pub fn main() {
  // Start Mnesia
  let assert Ok(Nil) = mesa.start()

  // Create a table (in-memory only)
  let assert Ok(users) = set.create("users", mesa.RamCopies)

  // Insert key-value pairs
  let assert Ok(Nil) = set.insert(users, "alice", 42)
  let assert Ok(Nil) = set.insert(users, "bob", 99)

  // Look up values
  let assert Ok(42) = set.lookup(from: users, key: "alice")

  // Check membership
  let assert Ok(True) = set.member(of: users, key: "alice")

  // Clean up
  let assert Ok(Nil) = set.delete(users)
  let assert Ok(Nil) = mesa.stop()
}
```

## Storage Modes

| Mode | Behavior | Use Case |
|------|----------|----------|
| `RamCopies` | In-memory only | Fast, ephemeral data |
| `DiscCopies` | In-memory + write-ahead log on disk | Fast reads, survives restarts |
| `DiscOnlyCopies` | On-disk only | Smaller memory footprint |

To use `DiscCopies` or `DiscOnlyCopies`, create a schema before starting Mnesia:

```gleam
let assert Ok(Nil) = mesa.create_schema()
let assert Ok(Nil) = mesa.start()
let assert Ok(table) = set.create("persistent_data", mesa.DiscCopies)
```

## Table Types

### Set — unique keys

```gleam
import mesa/set

let assert Ok(t) = set.create("cache", mesa.RamCopies)
let assert Ok(Nil) = set.insert(t, "key", "value")       // overwrites if exists
let assert Ok(Nil) = set.insert_new(t, "key", "value2")   // Error(KeyAlreadyPresent)
let assert Ok("value") = set.lookup(from: t, key: "key")
let assert Ok(True) = set.member(of: t, key: "key")
```

### Bag — multiple distinct values per key

```gleam
import mesa/bag

let assert Ok(t) = bag.create("tags", mesa.RamCopies)
let assert Ok(Nil) = bag.insert(t, "color", "red")
let assert Ok(Nil) = bag.insert(t, "color", "blue")
let assert Ok(Nil) = bag.insert(t, "color", "red")    // ignored (duplicate)
let assert Ok(["red", "blue"]) = bag.lookup(from: t, key: "color")
```

## Transactions

Wrap operations in a transaction for atomic, all-or-nothing behavior:

```gleam
let assert Ok(Nil) = mesa.transaction(fn() {
  let assert Ok(Nil) = set.insert(accounts, "alice", 100)
  let assert Ok(Nil) = set.insert(accounts, "bob", 200)
  Nil
})
```

## Schema Management

For disc-based tables, manage the Mnesia schema explicitly:

```gleam
// Create schema before starting (required for DiscCopies / DiscOnlyCopies)
let assert Ok(Nil) = mesa.create_schema()
let assert Ok(Nil) = mesa.start()

// After restart, wait for disc tables to load
let assert Ok(Nil) = mesa.wait_for_tables(["users", "sessions"], 5000)

// To destroy all disc data (Mnesia must be stopped first)
let assert Ok(Nil) = mesa.stop()
let assert Ok(Nil) = mesa.delete_schema()
```

## API Overview

### Lifecycle (`mesa`)

| Function | Description |
|----------|-------------|
| `start()` | Start Mnesia |
| `stop()` | Stop Mnesia |
| `create_schema()` | Create disc schema for the local node |
| `delete_schema()` | Delete disc schema (destroys all disc data) |
| `transaction(fn)` | Run a function in an atomic transaction |
| `wait_for_tables(tables, timeout)` | Wait for tables to load after restart |

### Tables (`mesa/set` and `mesa/bag`)

Both `set` and `bag` share the same API surface:

| Function | Description |
|----------|-------------|
| `create(name, storage)` | Create a new table |
| `delete(table)` | Delete a table and its data |
| `with_table(name, storage, fn)` | Auto-deleting callback |
| `insert(table, key, value)` | Insert a key-value pair |
| `insert_list(table, entries)` | Batch insert |
| `insert_new(table, key, value)` | Insert if key absent (set only) |
| `lookup(table, key)` | Get value(s) for key |
| `member(table, key)` | Check if key exists |
| `delete_key(table, key)` | Remove by key |
| `delete_object(table, key, value)` | Remove a specific pair |
| `delete_all(table)` | Clear all entries |
| `to_list(table)` | Get all entries |
| `fold(table, acc, fn)` | Fold over entries |
| `size(table)` | Count entries |
| `update_counter(table, key, amount)` | Atomic increment (set only) |
| `info(table)` | Get table metadata |

## Error Handling

All operations return `Result(value, MesaError)`:

| Error | Cause |
|-------|-------|
| `NotFound` | Key doesn't exist (from `lookup`) |
| `KeyAlreadyPresent` | Key exists (from `insert_new`) |
| `TableAlreadyExists` | Table name taken (from `create`) |
| `TableDoesNotExist` | Table was deleted or never created |
| `NotStarted` | Mnesia isn't running |
| `TransactionAborted(String)` | Transaction failed |
| `SchemaError(String)` | Schema operation failed |
| `ErlangError(String)` | Catch-all for unexpected errors |

## Related Projects

- **[slate](https://hex.pm/packages/slate)** — Type-safe DETS wrapper (disk-only storage)
- **[shelf](https://hex.pm/packages/shelf)** — Persistent ETS tables backed by DETS
- **[bravo](https://hex.pm/packages/bravo)** — Type-safe ETS wrapper (in-memory)

## Development

```sh
gleam test    # Run the test suite
gleam build   # Build the project
gleam format  # Format source code
```

Further documentation can be found at <https://hexdocs.pm/mesa>.

## License

MIT
