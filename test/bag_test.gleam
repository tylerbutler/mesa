import gleam/list
import mesa
import mesa/bag
import startest/expect
import test_helpers.{setup, teardown}

// ── Bag: Create / Delete ────────────────────────────────────────────────

pub fn bag_create_test() {
  setup()
  let assert Ok(table) = bag.create("bag_create", mesa.RamCopies)
  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_table_already_exists_test() {
  setup()
  let assert Ok(table) = bag.create("bag_already_exists", mesa.RamCopies)

  bag.create("bag_already_exists", mesa.RamCopies)
  |> expect.to_equal(Error(mesa.TableAlreadyExists))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_nonexistent_table_test() {
  setup()
  let assert Ok(table) = bag.create("bag_del_noexist", mesa.RamCopies)
  let assert Ok(Nil) = bag.delete(table)

  bag.delete(table)
  |> expect.to_equal(Error(mesa.TableDoesNotExist))

  teardown()
}

// ── Bag: Insert / Lookup ────────────────────────────────────────────────

pub fn bag_insert_lookup_test() {
  setup()
  let assert Ok(table) = bag.create("bag_insert_lookup", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")
  let assert Ok(colors) = bag.lookup(from: table, key: "color")

  let assert True = list.contains(colors, "red")
  let assert True = list.contains(colors, "blue")

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_duplicate_ignored_test() {
  setup()
  let assert Ok(table) = bag.create("bag_dup_ignored", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(colors) = bag.lookup(from: table, key: "color")
  colors
  |> expect.to_equal(["red"])

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_lookup_empty_test() {
  setup()
  let assert Ok(table) = bag.create("bag_lookup_empty", mesa.RamCopies)

  bag.lookup(from: table, key: "nope")
  |> expect.to_equal(Ok([]))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_multiple_keys_test() {
  setup()
  let assert Ok(table) = bag.create("bag_multi_keys", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "shape", "circle")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")

  let assert Ok(colors) = bag.lookup(from: table, key: "color")
  list.length(colors)
  |> expect.to_equal(2)
  let assert Ok(shapes) = bag.lookup(from: table, key: "shape")
  shapes
  |> expect.to_equal(["circle"])

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_insert_integer_values_test() {
  setup()
  let assert Ok(table) = bag.create("bag_int_vals", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "scores", 10)
  let assert Ok(Nil) = bag.insert(table, "scores", 20)
  let assert Ok(Nil) = bag.insert(table, "scores", 30)
  let assert Ok(scores) = bag.lookup(from: table, key: "scores")
  list.length(scores)
  |> expect.to_equal(3)
  let assert True = list.contains(scores, 10)
  let assert True = list.contains(scores, 20)
  let assert True = list.contains(scores, 30)

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

// ── Bag: insert_list ────────────────────────────────────────────────────

pub fn bag_insert_list_test() {
  setup()
  let assert Ok(table) = bag.create("bag_insert_list", mesa.RamCopies)

  let assert Ok(Nil) =
    bag.insert_list(into: table, entries: [
      #("color", "red"),
      #("color", "blue"),
      #("shape", "circle"),
    ])
  let assert Ok(colors) = bag.lookup(from: table, key: "color")
  list.length(colors)
  |> expect.to_equal(2)
  let assert Ok(shapes) = bag.lookup(from: table, key: "shape")
  shapes
  |> expect.to_equal(["circle"])

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_insert_list_empty_test() {
  setup()
  let assert Ok(table) = bag.create("bag_insert_list_empty", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert_list(into: table, entries: [])
  bag.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

// ── Bag: Member ─────────────────────────────────────────────────────────

pub fn bag_member_test() {
  setup()
  let assert Ok(table) = bag.create("bag_member", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  bag.member(of: table, key: "color")
  |> expect.to_equal(Ok(True))
  bag.member(of: table, key: "shape")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_member_empty_table_test() {
  setup()
  let assert Ok(table) = bag.create("bag_member_empty", mesa.RamCopies)

  bag.member(of: table, key: "anything")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_member_after_delete_key_test() {
  setup()
  let assert Ok(table) = bag.create("bag_member_after_del", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.delete_key(from: table, key: "color")
  bag.member(of: table, key: "color")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

// ── Bag: Delete ─────────────────────────────────────────────────────────

pub fn bag_delete_object_test() {
  setup()
  let assert Ok(table) = bag.create("bag_delete_obj", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")
  let assert Ok(Nil) =
    bag.delete_object(from: table, key: "color", value: "red")

  bag.lookup(from: table, key: "color")
  |> expect.to_equal(Ok(["blue"]))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_object_last_value_test() {
  setup()
  let assert Ok(table) = bag.create("bag_del_obj_last", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) =
    bag.delete_object(from: table, key: "color", value: "red")

  // Key should be gone now
  bag.lookup(from: table, key: "color")
  |> expect.to_equal(Ok([]))
  bag.member(of: table, key: "color")
  |> expect.to_equal(Ok(False))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_object_nonexistent_test() {
  setup()
  let assert Ok(table) = bag.create("bag_del_obj_noexist", mesa.RamCopies)

  // Deleting a non-existent object should succeed silently
  let assert Ok(Nil) =
    bag.delete_object(from: table, key: "color", value: "red")

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_key_test() {
  setup()
  let assert Ok(table) = bag.create("bag_delete_key", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")
  let assert Ok(Nil) = bag.delete_key(from: table, key: "color")

  bag.lookup(from: table, key: "color")
  |> expect.to_equal(Ok([]))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_key_preserves_others_test() {
  setup()
  let assert Ok(table) = bag.create("bag_del_key_others", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "shape", "circle")
  let assert Ok(Nil) = bag.delete_key(from: table, key: "color")

  bag.lookup(from: table, key: "shape")
  |> expect.to_equal(Ok(["circle"]))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_key_nonexistent_test() {
  setup()
  let assert Ok(table) = bag.create("bag_del_key_noexist", mesa.RamCopies)

  let assert Ok(Nil) = bag.delete_key(from: table, key: "ghost")

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_all_test() {
  setup()
  let assert Ok(table) = bag.create("bag_delete_all", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "shape", "circle")
  let assert Ok(Nil) = bag.delete_all(from: table)
  bag.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_delete_all_empty_table_test() {
  setup()
  let assert Ok(table) = bag.create("bag_del_all_empty", mesa.RamCopies)

  let assert Ok(Nil) = bag.delete_all(from: table)
  bag.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

// ── Bag: Size ───────────────────────────────────────────────────────────

pub fn bag_size_test() {
  setup()
  let assert Ok(table) = bag.create("bag_size", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")
  bag.size(of: table)
  |> expect.to_equal(Ok(2))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_size_empty_test() {
  setup()
  let assert Ok(table) = bag.create("bag_size_empty", mesa.RamCopies)

  bag.size(of: table)
  |> expect.to_equal(Ok(0))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_size_multiple_keys_test() {
  setup()
  let assert Ok(table) = bag.create("bag_size_multi", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")
  let assert Ok(Nil) = bag.insert(table, "shape", "circle")
  // Size counts total records, not unique keys
  bag.size(of: table)
  |> expect.to_equal(Ok(3))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_size_after_delete_test() {
  setup()
  let assert Ok(table) = bag.create("bag_size_del", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")
  let assert Ok(Nil) =
    bag.delete_object(from: table, key: "color", value: "red")
  bag.size(of: table)
  |> expect.to_equal(Ok(1))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

// ── Bag: to_list ────────────────────────────────────────────────────────

pub fn bag_to_list_test() {
  setup()
  let assert Ok(table) = bag.create("bag_to_list", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "color", "blue")
  let assert Ok(entries) = bag.to_list(from: table)
  list.length(entries)
  |> expect.to_equal(2)
  let assert True = list.contains(entries, #("color", "red"))
  let assert True = list.contains(entries, #("color", "blue"))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_to_list_empty_test() {
  setup()
  let assert Ok(table) = bag.create("bag_to_list_empty", mesa.RamCopies)

  bag.to_list(from: table)
  |> expect.to_equal(Ok([]))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_to_list_multiple_keys_test() {
  setup()
  let assert Ok(table) = bag.create("bag_to_list_multi", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "color", "red")
  let assert Ok(Nil) = bag.insert(table, "shape", "circle")
  let assert Ok(entries) = bag.to_list(from: table)
  list.length(entries)
  |> expect.to_equal(2)
  let assert True = list.contains(entries, #("color", "red"))
  let assert True = list.contains(entries, #("shape", "circle"))

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

// ── Bag: fold ───────────────────────────────────────────────────────────

pub fn bag_fold_test() {
  setup()
  let assert Ok(table) = bag.create("bag_fold", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "a", 10)
  let assert Ok(Nil) = bag.insert(table, "a", 20)
  let assert Ok(Nil) = bag.insert(table, "b", 30)
  let assert Ok(total) =
    bag.fold(over: table, from: 0, with: fn(sum, _key, val) { sum + val })
  total
  |> expect.to_equal(60)

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_fold_empty_test() {
  setup()
  let assert Ok(table) = bag.create("bag_fold_empty", mesa.RamCopies)

  let assert Ok(result) =
    bag.fold(over: table, from: 42, with: fn(acc, _k, _v) { acc })
  result
  |> expect.to_equal(42)

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_fold_collect_values_test() {
  setup()
  let assert Ok(table) = bag.create("bag_fold_vals", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "x", "a")
  let assert Ok(Nil) = bag.insert(table, "x", "b")
  let assert Ok(Nil) = bag.insert(table, "y", "c")
  let assert Ok(values) =
    bag.fold(over: table, from: [], with: fn(acc, _key, val) { [val, ..acc] })
  list.length(values)
  |> expect.to_equal(3)
  let assert True = list.contains(values, "a")
  let assert True = list.contains(values, "b")
  let assert True = list.contains(values, "c")

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

// ── Bag: with_table ─────────────────────────────────────────────────────

pub fn bag_with_table_test() {
  setup()

  let assert Ok(result) =
    bag.with_table("bag_with_table", mesa.RamCopies, fn(table) {
      let assert Ok(Nil) = bag.insert(table, "color", "red")
      bag.lookup(from: table, key: "color")
    })
  result
  |> expect.to_equal(["red"])

  teardown()
}

pub fn bag_with_table_cleans_up_on_error_test() {
  setup()

  let result =
    bag.with_table("bag_with_table_err", mesa.RamCopies, fn(_table) {
      Error(mesa.NotFound)
    })
  result
  |> expect.to_equal(Error(mesa.NotFound))

  // Table should be deleted — creating with same name should succeed
  let assert Ok(table) =
    bag.create("bag_with_table_err", mesa.RamCopies)
  let assert Ok(Nil) = bag.delete(table)

  teardown()
}

// ── Bag: Info ───────────────────────────────────────────────────────────

pub fn bag_info_test() {
  setup()
  let assert Ok(table) = bag.create("bag_info", mesa.RamCopies)

  let assert Ok(Nil) = bag.insert(table, "a", 1)
  let assert Ok(Nil) = bag.insert(table, "a", 2)
  let assert Ok(info) = bag.info(table)
  info.size
  |> expect.to_equal(2)
  info.storage_mode
  |> expect.to_equal(mesa.RamCopies)
  let assert True = info.memory_words > 0

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}

pub fn bag_info_empty_test() {
  setup()
  let assert Ok(table) = bag.create("bag_info_empty", mesa.RamCopies)

  let assert Ok(info) = bag.info(table)
  info.size
  |> expect.to_equal(0)

  let assert Ok(Nil) = bag.delete(table)
  teardown()
}
