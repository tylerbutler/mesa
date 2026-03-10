import gleam/list
import mesa
import mesa/set
import startest/expect
import test_helpers.{setup, teardown}

// ── Set: Create / Delete ────────────────────────────────────────────────

pub fn set_create_test() {
  setup()
  let assert Ok(table) = set.create("set_create_test", mesa.RamCopies)
  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_table_already_exists_test() {
  setup()
  let assert Ok(table) = set.create("set_already_exists", mesa.RamCopies)

  set.create("set_already_exists", mesa.RamCopies)
  |> expect.to_equal(Error(mesa.TableAlreadyExists))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_nonexistent_table_test() {
  setup()
  let assert Ok(table) = set.create("set_del_noexist", mesa.RamCopies)
  let assert Ok(Nil) = set.delete(table)

  // Deleting again should error
  set.delete(table)
  |> expect.to_equal(Error(mesa.TableDoesNotExist))

  teardown()
}

// ── Set: Insert / Lookup ────────────────────────────────────────────────

pub fn set_insert_lookup_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_lookup", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "alice", 42)
  set.lookup(from: table, key: "alice")
  |> expect.to_equal(Ok(42))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_overwrites_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_overwrite", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "first")
  let assert Ok(Nil) = set.insert(table, "key", "second")
  set.lookup(from: table, key: "key")
  |> expect.to_equal(Ok("second"))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_multiple_keys_test() {
  setup()
  let assert Ok(table) = set.create("set_multi_keys", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "a", 1)
  let assert Ok(Nil) = set.insert(table, "b", 2)
  let assert Ok(Nil) = set.insert(table, "c", 3)

  set.lookup(from: table, key: "a")
  |> expect.to_equal(Ok(1))
  set.lookup(from: table, key: "b")
  |> expect.to_equal(Ok(2))
  set.lookup(from: table, key: "c")
  |> expect.to_equal(Ok(3))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_integer_keys_test() {
  setup()
  let assert Ok(table) = set.create("set_int_keys", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, 1, "one")
  let assert Ok(Nil) = set.insert(table, 2, "two")
  set.lookup(from: table, key: 1)
  |> expect.to_equal(Ok("one"))
  set.lookup(from: table, key: 2)
  |> expect.to_equal(Ok("two"))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_tuple_values_test() {
  setup()
  let assert Ok(table) = set.create("set_tuple_vals", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "coord", #(10, 20))
  set.lookup(from: table, key: "coord")
  |> expect.to_equal(Ok(#(10, 20)))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_list_values_test() {
  setup()
  let assert Ok(table) = set.create("set_list_vals", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "items", [1, 2, 3])
  set.lookup(from: table, key: "items")
  |> expect.to_equal(Ok([1, 2, 3]))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_lookup_not_found_test() {
  setup()
  let assert Ok(table) = set.create("set_lookup_nf", mesa.RamCopies)

  set.lookup(from: table, key: "nobody")
  |> expect.to_equal(Error(mesa.NotFound))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_lookup_after_delete_key_test() {
  setup()
  let assert Ok(table) = set.create("set_lookup_after_del", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "value")
  let assert Ok(Nil) = set.delete_key(from: table, key: "key")

  set.lookup(from: table, key: "key")
  |> expect.to_equal(Error(mesa.NotFound))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: insert_new ─────────────────────────────────────────────────────

pub fn set_insert_new_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_new", mesa.RamCopies)

  let assert Ok(Nil) = set.insert_new(table, "alice", 42)
  set.insert_new(into: table, key: "alice", value: 99)
  |> expect.to_equal(Error(mesa.KeyAlreadyPresent))

  set.lookup(from: table, key: "alice")
  |> expect.to_equal(Ok(42))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_new_different_keys_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_new_diff", mesa.RamCopies)

  let assert Ok(Nil) = set.insert_new(table, "a", 1)
  let assert Ok(Nil) = set.insert_new(table, "b", 2)
  set.size(of: table)
  |> expect.to_equal(Ok(2))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: insert_list ────────────────────────────────────────────────────

pub fn set_insert_list_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_list", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("a", 1), #("b", 2), #("c", 3)])
  set.size(of: table)
  |> expect.to_equal(Ok(3))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_list_values_retrievable_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_list_ret", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("x", 10), #("y", 20)])
  set.lookup(from: table, key: "x")
  |> expect.to_equal(Ok(10))
  set.lookup(from: table, key: "y")
  |> expect.to_equal(Ok(20))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_list_empty_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_list_empty", mesa.RamCopies)

  let assert Ok(Nil) = set.insert_list(into: table, entries: [])
  set.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_insert_list_overwrites_test() {
  setup()
  let assert Ok(table) = set.create("set_insert_list_ow", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "old")
  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("key", "new")])
  set.lookup(from: table, key: "key")
  |> expect.to_equal(Ok("new"))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: Member ─────────────────────────────────────────────────────────

pub fn set_member_test() {
  setup()
  let assert Ok(table) = set.create("set_member", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "alice", 42)
  set.member(of: table, key: "alice")
  |> expect.to_equal(Ok(True))
  set.member(of: table, key: "nobody")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_member_empty_table_test() {
  setup()
  let assert Ok(table) = set.create("set_member_empty", mesa.RamCopies)

  set.member(of: table, key: "anything")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_member_after_delete_test() {
  setup()
  let assert Ok(table) = set.create("set_member_after_del", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "val")
  let assert Ok(Nil) = set.delete_key(from: table, key: "key")
  set.member(of: table, key: "key")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: Delete ─────────────────────────────────────────────────────────

pub fn set_delete_key_test() {
  setup()
  let assert Ok(table) = set.create("set_delete_key", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "alice", 42)
  let assert Ok(Nil) = set.delete_key(from: table, key: "alice")
  set.member(of: table, key: "alice")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_key_nonexistent_test() {
  setup()
  let assert Ok(table) = set.create("set_del_key_noexist", mesa.RamCopies)

  // Deleting a key that doesn't exist should succeed silently
  let assert Ok(Nil) = set.delete_key(from: table, key: "ghost")

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_key_preserves_others_test() {
  setup()
  let assert Ok(table) = set.create("set_del_key_others", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("a", 1), #("b", 2), #("c", 3)])
  let assert Ok(Nil) = set.delete_key(from: table, key: "b")
  set.size(of: table)
  |> expect.to_equal(Ok(2))
  set.lookup(from: table, key: "a")
  |> expect.to_equal(Ok(1))
  set.lookup(from: table, key: "c")
  |> expect.to_equal(Ok(3))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_object_test() {
  setup()
  let assert Ok(table) = set.create("set_del_obj", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "value")
  let assert Ok(Nil) =
    set.delete_object(from: table, key: "key", value: "value")
  set.member(of: table, key: "key")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_object_wrong_value_test() {
  setup()
  let assert Ok(table) = set.create("set_del_obj_wrong", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "correct")
  // delete_object with wrong value should not remove the entry
  let assert Ok(Nil) =
    set.delete_object(from: table, key: "key", value: "wrong")
  set.lookup(from: table, key: "key")
  |> expect.to_equal(Ok("correct"))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_all_test() {
  setup()
  let assert Ok(table) = set.create("set_delete_all", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("a", 1), #("b", 2)])
  let assert Ok(Nil) = set.delete_all(from: table)
  set.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_all_empty_table_test() {
  setup()
  let assert Ok(table) = set.create("set_del_all_empty", mesa.RamCopies)

  let assert Ok(Nil) = set.delete_all(from: table)
  set.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_delete_all_then_insert_test() {
  setup()
  let assert Ok(table) = set.create("set_del_all_reinsert", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "old")
  let assert Ok(Nil) = set.delete_all(from: table)
  let assert Ok(Nil) = set.insert(table, "key", "new")
  set.lookup(from: table, key: "key")
  |> expect.to_equal(Ok("new"))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: to_list ────────────────────────────────────────────────────────

pub fn set_to_list_test() {
  setup()
  let assert Ok(table) = set.create("set_to_list", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "alice", 42)
  let assert Ok(entries) = set.to_list(from: table)
  entries
  |> expect.to_equal([#("alice", 42)])

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_to_list_empty_test() {
  setup()
  let assert Ok(table) = set.create("set_to_list_empty", mesa.RamCopies)

  set.to_list(from: table)
  |> expect.to_equal(Ok([]))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_to_list_multiple_test() {
  setup()
  let assert Ok(table) = set.create("set_to_list_multi", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("a", 1), #("b", 2), #("c", 3)])
  let assert Ok(entries) = set.to_list(from: table)
  // Order is not guaranteed, so check length and contents
  list.length(entries)
  |> expect.to_equal(3)
  let assert True = list.contains(entries, #("a", 1))
  let assert True = list.contains(entries, #("b", 2))
  let assert True = list.contains(entries, #("c", 3))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: fold ───────────────────────────────────────────────────────────

pub fn set_fold_test() {
  setup()
  let assert Ok(table) = set.create("set_fold", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("a", 10), #("b", 20), #("c", 30)])
  let assert Ok(total) =
    set.fold(over: table, from: 0, with: fn(sum, _key, val) { sum + val })
  total
  |> expect.to_equal(60)

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_fold_empty_test() {
  setup()
  let assert Ok(table) = set.create("set_fold_empty", mesa.RamCopies)

  let assert Ok(result) =
    set.fold(over: table, from: 0, with: fn(acc, _k, _v) { acc + 1 })
  result
  |> expect.to_equal(0)

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_fold_collect_keys_test() {
  setup()
  let assert Ok(table) = set.create("set_fold_keys", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("x", 1), #("y", 2), #("z", 3)])
  let assert Ok(keys) =
    set.fold(over: table, from: [], with: fn(acc, key, _val) { [key, ..acc] })
  list.length(keys)
  |> expect.to_equal(3)
  let assert True = list.contains(keys, "x")
  let assert True = list.contains(keys, "y")
  let assert True = list.contains(keys, "z")

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: size ───────────────────────────────────────────────────────────

pub fn set_size_test() {
  setup()
  let assert Ok(table) = set.create("set_size", mesa.RamCopies)

  set.size(of: table)
  |> expect.to_equal(Ok(0))
  let assert Ok(Nil) = set.insert(table, "a", 1)
  set.size(of: table)
  |> expect.to_equal(Ok(1))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_size_after_deletes_test() {
  setup()
  let assert Ok(table) = set.create("set_size_del", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("a", 1), #("b", 2), #("c", 3)])
  set.size(of: table)
  |> expect.to_equal(Ok(3))

  let assert Ok(Nil) = set.delete_key(from: table, key: "b")
  set.size(of: table)
  |> expect.to_equal(Ok(2))

  let assert Ok(Nil) = set.delete_all(from: table)
  set.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_size_insert_overwrite_unchanged_test() {
  setup()
  let assert Ok(table) = set.create("set_size_ow", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "key", "v1")
  set.size(of: table)
  |> expect.to_equal(Ok(1))

  let assert Ok(Nil) = set.insert(table, "key", "v2")
  // Overwrite should not change size
  set.size(of: table)
  |> expect.to_equal(Ok(1))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: Counter ────────────────────────────────────────────────────────

pub fn set_update_counter_test() {
  setup()
  let assert Ok(table) = set.create("set_counter", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "views", 0)
  set.update_counter(in: table, key: "views", increment: 1)
  |> expect.to_equal(Ok(1))
  set.update_counter(in: table, key: "views", increment: 10)
  |> expect.to_equal(Ok(11))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_update_counter_negative_test() {
  setup()
  let assert Ok(table) = set.create("set_counter_neg", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "balance", 100)
  set.update_counter(in: table, key: "balance", increment: -30)
  |> expect.to_equal(Ok(70))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_update_counter_auto_create_test() {
  setup()
  let assert Ok(table) = set.create("set_counter_auto", mesa.RamCopies)

  // Counter on a missing key auto-creates with the increment as value
  set.update_counter(in: table, key: "new_key", increment: 5)
  |> expect.to_equal(Ok(5))

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

// ── Set: with_table ─────────────────────────────────────────────────────

pub fn set_with_table_test() {
  setup()

  let assert Ok(result) =
    set.with_table("set_with_table", mesa.RamCopies, fn(table) {
      let assert Ok(Nil) = set.insert(table, "key", "value")
      set.lookup(from: table, key: "key")
    })
  result
  |> expect.to_equal("value")

  teardown()
}

pub fn set_with_table_cleans_up_on_error_test() {
  setup()

  let result =
    set.with_table("set_with_table_err", mesa.RamCopies, fn(_table) {
      Error(mesa.NotFound)
    })
  result
  |> expect.to_equal(Error(mesa.NotFound))

  // Table should be deleted — creating with same name should succeed
  let assert Ok(table) =
    set.create("set_with_table_err", mesa.RamCopies)
  let assert Ok(Nil) = set.delete(table)

  teardown()
}

// ── Set: Info ───────────────────────────────────────────────────────────

pub fn set_info_test() {
  setup()
  let assert Ok(table) = set.create("set_info", mesa.RamCopies)

  let assert Ok(Nil) = set.insert(table, "a", 1)
  let assert Ok(info) = set.info(table)
  info.size
  |> expect.to_equal(1)
  info.storage_mode
  |> expect.to_equal(mesa.RamCopies)

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_info_empty_test() {
  setup()
  let assert Ok(table) = set.create("set_info_empty", mesa.RamCopies)

  let assert Ok(info) = set.info(table)
  info.size
  |> expect.to_equal(0)
  // Memory should still be positive (table overhead)
  let assert True = info.memory_words > 0

  let assert Ok(Nil) = set.delete(table)
  teardown()
}

pub fn set_info_reflects_size_test() {
  setup()
  let assert Ok(table) = set.create("set_info_size", mesa.RamCopies)

  let assert Ok(Nil) =
    set.insert_list(into: table, entries: [#("a", 1), #("b", 2), #("c", 3)])
  let assert Ok(info) = set.info(table)
  info.size
  |> expect.to_equal(3)

  let assert Ok(Nil) = set.delete(table)
  teardown()
}
