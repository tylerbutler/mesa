# Copilot Instructions for mesa

## Build and Test

```bash
gleam build              # Compile
gleam test               # Run all tests
gleam check              # Type check only
gleam format src test    # Format code
just ci                  # Full CI: format-check, check, test, build --warnings-as-errors
```

Gleam's test runner (`startest`) discovers test functions by the `_test` suffix — there is no built-in way to run a single test. To run one test file, temporarily comment out other imports or isolate the file.

## Architecture

This is a Gleam library (Erlang target only) wrapping Erlang's Mnesia distributed database. The module is named `mesa` instead of `mnesia` to avoid colliding with Erlang's built-in `mnesia` module.

### Three modules

`mesa` provides shared types (`MesaError`, `StorageMode`, `TableInfo`), lifecycle (`start`, `stop`, `create_schema`), and transaction support. `mesa/set` and `mesa/bag` each expose an identical public API surface (`create`, `delete`, `insert`, `lookup`, `fold`, `with_table`, etc.) but use separate opaque types (`Table(k, v)`) to enforce type safety at compile time. Key difference: `set.lookup` returns a single value, `bag.lookup` returns `List(v)`.

### FFI layer

All modules call into a single Erlang FFI file (`src/mesa_ffi.erl`). The FFI wraps every `mnesia:*` call in try-catch and translates Erlang error tuples to atoms that map to the `MesaError` Gleam type. When adding new Mnesia operations, add the Erlang wrapper in `mesa_ffi.erl`, then add `@external` bindings in the relevant Gleam module(s).

### Key-value abstraction

Mnesia records are stored as `{TableName, Key, Value}` tuples. Users see `(k, v)` pairs. The FFI handles the conversion.

## Conventions

- All public functions return `Result` types — never raise exceptions.
- Use exhaustive pattern matching; avoid catch-all `_` patterns where practical.
- Document public functions with `///` doc comments.
- Format with `gleam format` (enforced in CI).
- Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/) with lowercase subjects. Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`. Max 72 char header.

## Testing patterns

- Tests use `startest` (not `gleeunit`). The entry point is `test/mesa_test.gleam` calling `startest.run()`.
- Each test calls `setup()` (starts Mnesia) and `teardown()` (stops Mnesia) from `test/test_helpers.gleam`.
- Test functions are named `{module}_{operation}_test` (e.g., `set_insert_lookup_test`).
- Test functions must return `Nil`, not `Result`. Use `let assert Ok(...)` for success paths.
- Assertions use `let assert Ok(...)` for expected-success paths and `|> expect.to_equal(...)` for specific value checks.

## Changelog

New changes require a changelog entry via `changie new` (aliased as `just change`). CI checks for a `.changes/unreleased/` entry on PRs.
