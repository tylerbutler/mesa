# mesa

## Project Overview

Type-safe Gleam wrapper for Erlang Mnesia, the built-in distributed database. Provides persistent key-value storage with transactions, targeting the Erlang (BEAM) runtime.

## Build Commands

```bash
gleam build              # Compile project
gleam test               # Run tests
gleam check              # Type check without building
gleam format src test    # Format code
gleam docs build         # Generate documentation
```

## Just Commands

```bash
just deps         # Download dependencies
just build        # Build project
just test         # Run tests
just format       # Format code
just format-check # Check formatting
just check        # Type check
just docs         # Build documentation
just ci           # Run all CI checks (format, check, test, build)
just pr           # Alias for ci (use before PR)
just main         # Extended checks for main branch
just clean        # Remove build artifacts
```

## Project Structure

```
src/
├── mesa.gleam              # Shared types (MesaError, StorageMode, TableInfo), lifecycle, transactions
├── mesa_ffi.erl            # Erlang FFI wrapping mnesia:* calls
└── mesa/
    ├── set.gleam           # Set tables (unique keys)
    └── bag.gleam           # Bag tables (multiple distinct values per key)
test/
├── mesa_test.gleam         # Test entry point (startest.run)
├── test_helpers.gleam      # Shared test utilities (setup, teardown)
├── set_test.gleam          # Set table tests
├── bag_test.gleam          # Bag table tests
└── transaction_test.gleam  # Transaction tests
```

## Architecture

### Module Organization

- **`mesa`**: Shared types — `MesaError`, `StorageMode`, `TableInfo`; lifecycle — `start`, `stop`, `create_schema`; transactions — `transaction`
- **`mesa/set`**: Set tables — one value per key, `insert` overwrites
- **`mesa/bag`**: Bag tables — multiple distinct values per key
- **`mesa_ffi.erl`**: Erlang FFI wrapping `mnesia:*` calls with try-catch error translation

### FFI Pattern

Gleam `StorageMode` constructors map to Mnesia storage options:
- `RamCopies` → `{ram_copies, [node()]}`
- `DiscCopies` → `{disc_copies, [node()]}`
- `DiscOnlyCopies` → `{disc_only_copies, [node()]}`

Mnesia errors map to `MesaError` constructors:
- `no_exists` → `TableDoesNotExist`
- `{already_exists, _}` → `TableAlreadyExists`
- `{not_active, _}` → `NotStarted`
- Transaction aborts → `TransactionAborted(String)`
- Any other error → `ErlangError(String)`

### Key Design Decisions

- **Dirty operations by default**: All CRUD uses `mnesia:dirty_*` for speed. Use `mesa.transaction()` for ACID.
- **Key-value abstraction**: Mnesia records stored as `{TableName, Key, Value}` — users see `(k, v)` pairs.
- **Module name**: `mesa` to avoid Erlang module name collision with `mnesia`.
- **Opaque table handles**: `set.Table(k, v)`, `bag.Table(k, v)` enforce type safety.

## Dependencies

### Runtime
- `gleam_stdlib` - Standard library
- `gleam_erlang` - Erlang interop

### Development
- `startest` - Testing framework

## Testing

```bash
just test
# or
gleam test
```

Tests create RAM-only Mnesia tables and clean them up after each test.

## Tool Versions

Managed via `.tool-versions` (source of truth for CI):
- Erlang 27.2.1
- Gleam 1.14.0
- just 1.38.0

## CI/CD

### Workflows
- **ci.yml**: Format check, type check, build, test
- **pr.yml**: PR title validation (commitlint), changelog entry check (changie)
- **release.yml**: Automated versioning via changie-release
- **auto-tag.yml**: Auto-tag on release PR merge
- **publish.yml**: Publish to Hex.pm on tag push

## Conventions

- Use Result types over exceptions
- Exhaustive pattern matching
- Follow `gleam format` output
- Keep public API minimal
- Document public functions with `///` comments

## Commit Messages

Use [Conventional Commits](https://www.conventionalcommits.org/):

```
feat(set): add batch insert support
fix(bag): handle concurrent access correctly
docs: update installation instructions
```

Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`
