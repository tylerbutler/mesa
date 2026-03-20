import gleam/list
import mesa
import mesa/bag
import mesa/set
import startest/expect
import test_helpers.{cleanup_mnesia_dir, setup, teardown}

// ── Transaction: Commit ─────────────────────────────────────────────────

pub fn transaction_commit_test() {
  setup()
  let assert Ok(table) = set.create("tx_commit", mesa.RamCopies)

  let assert Ok(Nil) =
    mesa.transaction(fn() {
      let assert Ok(Nil) = set.insert(table, "a", 1)
      let assert Ok(Nil) = set.insert(table, "b", 2)
      Nil
    })

  set.lookup(from: table, key: "a")
  |> expect.to_equal(Ok(1))
  set.lookup(from: table, key: "b")
  |> expect.to_equal(Ok(2))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Transaction: Return value ───────────────────────────────────────────

pub fn transaction_returns_value_test() {
  setup()
  let assert Ok(table) = set.create("tx_return", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", 42)
  let assert Ok(result) =
    mesa.transaction(fn() {
      let assert Ok(val) = set.lookup(from: table, key: "key")
      val
    })
  result
  |> expect.to_equal(42)

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Transaction: Reads ──────────────────────────────────────────────────

pub fn transaction_read_test() {
  setup()
  let assert Ok(table) = set.create("tx_read", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "x", 100)
  let assert Ok(result) =
    mesa.transaction(fn() {
      let assert Ok(v) = set.lookup(from: table, key: "x")
      v * 2
    })
  result
  |> expect.to_equal(200)

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Transaction: Multiple tables ────────────────────────────────────────

pub fn transaction_multiple_tables_test() {
  setup()
  let assert Ok(users) = set.create("tx_users", mesa.RamCopies)
  let assert Ok(tags) = bag.create("tx_tags", mesa.RamCopies)

  let assert Ok(Nil) =
    mesa.transaction(fn() {
      let assert Ok(Nil) = set.insert(users, "alice", 42)
      let assert Ok(Nil) = bag.insert(tags, "alice", "admin")
      let assert Ok(Nil) = bag.insert(tags, "alice", "user")
      Nil
    })

  set.lookup(from: users, key: "alice")
  |> expect.to_equal(Ok(42))
  let assert Ok(alice_tags) = bag.lookup(from: tags, key: "alice")
  let assert True = {
    list.length(alice_tags) == 2
  }

  let assert Ok(Nil) = set.delete(users)
  let assert Ok(Nil) = bag.delete(tags)
  teardown()
}

// ── Transaction: Write then read ────────────────────────────────────────

pub fn transaction_write_then_read_test() {
  setup()
  let assert Ok(table) = set.create("tx_wr", mesa.RamCopies)

  let assert Ok(result) =
    mesa.transaction(fn() {
      let assert Ok(Nil) = set.insert(table, "key", "value")
      let assert Ok(v) = set.lookup(from: table, key: "key")
      v
    })
  result
  |> expect.to_equal("value")

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Transaction: Nested operations ──────────────────────────────────────

pub fn transaction_batch_insert_test() {
  setup()
  let assert Ok(table) = set.create("tx_batch", mesa.RamCopies)

  let assert Ok(Nil) =
    mesa.transaction(fn() {
      let assert Ok(Nil) =
        set.insert_list(into: table, entries: [
          #("a", 1),
          #("b", 2),
          #("c", 3),
          #("d", 4),
          #("e", 5),
        ])
      Nil
    })

  set.size(of: table)
  |> expect.to_equal(Ok(5))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Lifecycle tests ─────────────────────────────────────────────────────

pub fn start_stop_test() {
  let assert Ok(Nil) = mesa.start()
  let assert Ok(Nil) = mesa.stop()
  Nil
}

pub fn start_is_idempotent_test() {
  let assert Ok(Nil) = mesa.start()
  let assert Ok(Nil) = mesa.start()
  let assert Ok(Nil) = mesa.stop()
  Nil
}

pub fn start_stop_start_test() {
  let assert Ok(Nil) = mesa.start()
  let assert Ok(table) = set.create("restart_test", mesa.RamCopies)
  let assert Ok(Nil) = set.insert(table, "key", "val")
  let assert Ok(Nil) = set.delete(table)
  let assert Ok(Nil) = mesa.stop()

  // Restart and verify fresh state
  let assert Ok(Nil) = mesa.start()
  let assert Ok(table2) = set.create("restart_test", mesa.RamCopies)
  set.size(of: table2)
  |> expect.to_equal(Ok(0))
  let assert Ok(Nil) = set.delete(table2)
  let assert Ok(Nil) = mesa.stop()
  Nil
}

// ── Schema tests ────────────────────────────────────────────────────────

pub fn create_schema_test() {
  // create_schema must be called before start
  let assert Ok(Nil) = mesa.create_schema()
  let assert Ok(Nil) = mesa.start()

  // Verify we can use disc_copies with a schema present
  let assert Ok(table) = set.create("schema_disc_set", mesa.DiscCopies)
  let assert Ok(Nil) = set.insert(table, "key", "val")
  set.lookup(from: table, key: "key")
  |> expect.to_equal(Ok("val"))
  let assert Ok(Nil) = set.delete(table)

  let assert Ok(Nil) = mesa.stop()
  let assert Ok(Nil) = mesa.delete_schema()
  let assert Ok(Nil) = cleanup_mnesia_dir()
  Nil
}

pub fn create_schema_is_idempotent_test() {
  let assert Ok(Nil) = mesa.create_schema()
  // Calling again should succeed (already_exists is treated as ok)
  let assert Ok(Nil) = mesa.create_schema()

  let assert Ok(Nil) = mesa.start()
  let assert Ok(Nil) = mesa.stop()
  let assert Ok(Nil) = mesa.delete_schema()
  let assert Ok(Nil) = cleanup_mnesia_dir()
  Nil
}

pub fn delete_schema_test() {
  let assert Ok(Nil) = mesa.create_schema()
  let assert Ok(Nil) = mesa.start()
  let assert Ok(Nil) = mesa.stop()

  // delete_schema requires Mnesia to be stopped
  let assert Ok(Nil) = mesa.delete_schema()
  let assert Ok(Nil) = cleanup_mnesia_dir()
  Nil
}

pub fn create_schema_after_delete_test() {
  // Create, delete, then recreate — full lifecycle
  let assert Ok(Nil) = mesa.create_schema()
  let assert Ok(Nil) = mesa.start()
  let assert Ok(Nil) = mesa.stop()
  let assert Ok(Nil) = mesa.delete_schema()
  let assert Ok(Nil) = cleanup_mnesia_dir()

  // Should be able to create again
  let assert Ok(Nil) = mesa.create_schema()
  let assert Ok(Nil) = mesa.start()
  let assert Ok(table) = set.create("schema_recreate", mesa.DiscCopies)
  let assert Ok(Nil) = set.insert(table, "a", 1)
  set.lookup(from: table, key: "a")
  |> expect.to_equal(Ok(1))
  let assert Ok(Nil) = set.delete(table)
  let assert Ok(Nil) = mesa.stop()
  let assert Ok(Nil) = mesa.delete_schema()
  let assert Ok(Nil) = cleanup_mnesia_dir()
  Nil
}

pub fn disc_only_copies_with_schema_test() {
  let assert Ok(Nil) = mesa.create_schema()
  let assert Ok(Nil) = mesa.start()

  let assert Ok(table) = set.create("schema_disc_only", mesa.DiscOnlyCopies)
  let assert Ok(Nil) = set.insert(table, "x", 99)
  set.lookup(from: table, key: "x")
  |> expect.to_equal(Ok(99))

  // Verify info reports the correct storage mode
  let assert Ok(info) = set.info(table)
  info.storage_mode
  |> expect.to_equal(mesa.DiscOnlyCopies)

  let assert Ok(Nil) = set.delete(table)
  let assert Ok(Nil) = mesa.stop()
  let assert Ok(Nil) = mesa.delete_schema()
  let assert Ok(Nil) = cleanup_mnesia_dir()
  Nil
}

pub fn disc_copies_survives_restart_test() {
  let assert Ok(Nil) = mesa.create_schema()
  let assert Ok(Nil) = mesa.start()

  let assert Ok(table) = set.create("schema_persist", mesa.DiscCopies)
  let assert Ok(Nil) = set.insert(table, "persist_key", "persist_val")
  let assert Ok(Nil) = mesa.stop()

  // Restart — disc_copies data should survive
  let assert Ok(Nil) = mesa.start()
  // Wait for the table to be available after restart
  let assert Ok(Nil) = mesa.wait_for_tables(["schema_persist"], 5000)

  set.lookup(from: table, key: "persist_key")
  |> expect.to_equal(Ok("persist_val"))

  let assert Ok(Nil) = set.delete(table)
  let assert Ok(Nil) = mesa.stop()
  let assert Ok(Nil) = mesa.delete_schema()
  let assert Ok(Nil) = cleanup_mnesia_dir()
  Nil
}
