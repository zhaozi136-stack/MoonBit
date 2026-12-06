///|
/// Word-level diff demo: diff two sample sentences and print the
/// marked-up text produced by `format_word_diff`.
/// Run with `moon run cmd/word_diff` from the project root.
fn main {
  let old_text = "the quick brown fox jumps over the lazy dog"
  let new_text = "the quick red fox leaps over the lazy dog"
  println("=== word diff ===")
  println(
    @lib.format_word_diff(@lib.diff_words(old_text, new_text)),
  )
}
