///|
/// Blackbox tests: exercise the public API exactly as a downstream
/// user of the `zhaozi136/moondiff` package would.
test "public api: diff, apply and stats" {
  let edits = @moondiff.diff_lines("one\ntwo\nthree\n", "one\n2\nthree\n")
  assert_eq(@moondiff.apply_edits(edits), "one\n2\nthree\n")
  let st = @moondiff.stats(edits)
  assert_eq(st.kept, 2)
  assert_eq(st.deleted, 1)
  assert_eq(st.inserted, 1)
}

///|
test "public api: unified and word diff" {
  assert_true(@moondiff.unified_diff("a\n", "b\n").contains("@@ -1 +1 @@"))
  assert_eq(
    @moondiff.format_word_diff(@moondiff.diff_words("a b", "a c")),
    "a [-b-] {+c+}",
  )
}
