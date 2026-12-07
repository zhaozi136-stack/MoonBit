///|
test "split_lines edge cases" {
  assert_eq(split_lines(""), [])
  assert_eq(split_lines("a\n"), ["a"])
  assert_eq(split_lines("a\nb"), ["a", "b"])
  assert_eq(split_lines("a\n\nb\n"), ["a", "", "b"])
  assert_eq(split_lines("a\r\nb\r\n"), ["a", "b"])
  assert_eq(join_lines(["a", "b"]), "a\nb\n")
  assert_eq(split_lines(join_lines(["x", "", "y"])), ["x", "", "y"])
}

///|
test "empty vs empty" {
  let edits = diff_lines("", "")
  assert_eq(edits, [])
  assert_eq(stats(edits), { kept: 0, deleted: 0, inserted: 0, })
  assert_eq(stats(edits).similarity(), 1.0)
  assert_eq(unified_diff("", ""), "")
}

///|
test "identical texts are all keeps" {
  let edits = diff_lines("a\nb\nc\n", "a\nb\nc\n")
  assert_eq(edits, [Keep("a"), Keep("b"), Keep("c")])
  assert_eq(stats(edits).similarity(), 1.0)
  assert_eq(unified_diff("a\nb\nc\n", "a\nb\nc\n"), "")
}

///|
test "pure insertion" {
  let edits = diff_lines("", "a\nb\n")
  assert_eq(edits, [Insert("a"), Insert("b")])
  assert_eq(apply_edits(edits), "a\nb\n")
  assert_eq(stats(edits), { kept: 0, deleted: 0, inserted: 2, })
}

///|
test "pure deletion" {
  let edits = diff_lines("a\nb\n", "")
  assert_eq(edits, [Delete("a"), Delete("b")])
  assert_eq(reconstruct_old(edits), ["a", "b"])
  assert_eq(reconstruct_new(edits), [])
}

///|
test "single line replacement" {
  let edits = diff_lines("a\nb\nc\n", "a\nx\nc\n")
  let st = stats(edits)
  assert_eq(st, { kept: 2, deleted: 1, inserted: 1, })
  assert_eq(reconstruct_old(edits), ["a", "b", "c"])
  assert_eq(reconstruct_new(edits), ["a", "x", "c"])
  assert_eq(apply_edits(edits), "a\nx\nc\n")
}

///|
test "interleaved changes round-trip" {
  let old_text = "1\n2\n3\n4\n5\n6\n7\n8\n"
  let new_text = "1\ntwo\n3\n4\nfive\n6\n7\n8\n9\n"
  let edits = diff_lines(old_text, new_text)
  assert_eq(reconstruct_old(edits), split_lines(old_text))
  assert_eq(reconstruct_new(edits), split_lines(new_text))
  assert_eq(apply_edits(edits), new_text)
}

///|
test "unified diff single hunk" {
  let expected = "--- old\n" +
    "+++ new\n" +
    "@@ -1,3 +1,3 @@\n" +
    " a\n" +
    "-b\n" +
    "+x\n" +
    " c\n"
  assert_eq(unified_diff("a\nb\nc\n", "a\nx\nc\n"), expected)
}

///|
test "unified diff pure insertion header" {
  let expected = "--- old\n" +
    "+++ new\n" +
    "@@ -0,0 +1,2 @@\n" +
    "+a\n" +
    "+b\n"
  assert_eq(unified_diff("", "a\nb\n"), expected)
}

///|
/// Deterministic pseudo-random generator (LCG) for property tests.
fn lcg_next(state : Ref[Int32]) -> Int32 {
  // Small-modulus LCG (kept well inside 32-bit Int range).
  state.val = (state.val * 75 + 74) % 65537
  state.val
}

///|
test "random round-trip consistency" {
  let alphabet = ["a", "b", "c", "d"]
  let state = Ref(42)
  for _ in 0..<200 {
    // Build a random old document of 0..8 lines.
    let old_lines : Array[String] = []
    let n_old = lcg_next(state) % 9
    for _ in 0..<n_old {
      old_lines.push(alphabet[lcg_next(state) % 4])
    }
    // Derive a new document by random deletions / insertions / keeps.
    let new_lines : Array[String] = []
    for line in old_lines {
      let r = lcg_next(state) % 4
      if r == 0 {
        // delete: skip the line
        continue
      } else if r == 1 {
        new_lines.push(alphabet[lcg_next(state) % 4])
        new_lines.push(line)
      } else {
        new_lines.push(line)
      }
    }
    if lcg_next(state) % 2 == 0 {
      new_lines.push(alphabet[lcg_next(state) % 4])
    }
    let edits = diff_tokens(old_lines, new_lines)
    assert_eq(reconstruct_old(edits), old_lines)
    assert_eq(reconstruct_new(edits), new_lines)
    let st = stats(edits)
    assert_eq(st.old_lines(), old_lines.length())
    assert_eq(st.new_lines(), new_lines.length())
    // Edit distance (deleted + inserted) must not exceed the trivial bound.
    assert_true(
      st.deleted + st.inserted <= old_lines.length() + new_lines.length(),
    )
  }
}

///|
test "unified diff splits distant hunks" {
  let old_text = "L1\nL2\nL3\nL4\nL5\nL6\nL7\nL8\nL9\nL10\n" +
    "L11\nL12\nL13\nL14\nL15\nL16\nL17\nL18\nL19\nL20\n"
  let new_text = "L1\nX2\nL3\nL4\nL5\nL6\nL7\nL8\nL9\nL10\n" +
    "L11\nL12\nL13\nL14\nL15\nL16\nL17\nL18\nX19\nL20\n"
  let expected = "--- old\n" +
    "+++ new\n" +
    "@@ -1,5 +1,5 @@\n" +
    " L1\n" +
    "-L2\n" +
    "+X2\n" +
    " L3\n" +
    " L4\n" +
    " L5\n" +
    "@@ -16,5 +16,5 @@\n" +
    " L16\n" +
    " L17\n" +
    " L18\n" +
    "-L19\n" +
    "+X19\n" +
    " L20\n"
  assert_eq(unified_diff(old_text, new_text), expected)
}

///|
test "unified diff merges nearby hunks" {
  let old_text = "A1\nA2\nA3\nA4\nA5\nA6\nA7\nA8\nA9\nA10\nA11\nA12\n"
  let new_text = "A1\nA2\nA3\nA4\nB5\nA6\nA7\nB8\nA9\nA10\nA11\nA12\n"
  let expected = "--- old\n" +
    "+++ new\n" +
    "@@ -2,10 +2,10 @@\n" +
    " A2\n" +
    " A3\n" +
    " A4\n" +
    "-A5\n" +
    "+B5\n" +
    " A6\n" +
    " A7\n" +
    "-A8\n" +
    "+B8\n" +
    " A9\n" +
    " A10\n" +
    " A11\n"
  assert_eq(unified_diff(old_text, new_text), expected)
}

///|
test "word level diff and formatting" {
  let edits = diff_words("the quick brown fox", "the quick red fox jumps")
  assert_eq(edits, [
    Keep("the"),
    Keep("quick"),
    Delete("brown"),
    Insert("red"),
    Keep("fox"),
    Insert("jumps"),
  ])
  assert_eq(
    format_word_diff(edits),
    "the quick [-brown-] {+red+} fox {+jumps+}",
  )
  assert_eq(reconstruct_new(edits), ["the", "quick", "red", "fox", "jumps"])
  assert_eq(format_word_diff(diff_words("", "")), "")
}

///|
test "word diff edge cases" {
  // Empty against empty: no tokens at all.
  assert_eq(diff_words("", ""), [])
  assert_eq(format_word_diff(diff_words("", "")), "")
  // Empty against non-empty: pure insertion / pure deletion.
  assert_eq(diff_words("", "hello"), [Insert("hello")])
  assert_eq(diff_words("hello", ""), [Delete("hello")])
  // Punctuation-only "words" are still tokens.
  assert_eq(diff_words("...", "!!!"), [Delete("..."), Insert("!!!")])
  assert_eq(format_word_diff(diff_words("...", "!!!")), "[-...-] {+!!!+}")
  // Runs of whitespace are not tokens: extra spaces change nothing.
  assert_eq(diff_words("a  b", "a b"), [Keep("a"), Keep("b")])
  assert_eq(format_word_diff(diff_words("a  b", "a b")), "a b")
  // Leading/trailing whitespace changes nothing.
  assert_eq(
    diff_words("  hello world  ", "hello world"),
    [Keep("hello"), Keep("world")],
  )
  assert_eq(
    format_word_diff(diff_words("  hello world  ", "hello world")),
    "hello world",
  )
  // Full replacement: every old word deleted, every new word inserted.
  assert_eq(
    diff_words("one two three", "four five six"),
    [
      Delete("one"),
      Delete("two"),
      Delete("three"),
      Insert("four"),
      Insert("five"),
      Insert("six"),
    ],
  )
  assert_eq(
    format_word_diff(diff_words("one two three", "four five six")),
    "[-one-] [-two-] [-three-] {+four+} {+five+} {+six+}",
  )
}

///|
test "unified diff with zero context" {
  let expected = "--- old\n+++ new\n@@ -2 +2 @@\n-b\n+x\n"
  assert_eq(unified_diff_with_context("a\nb\nc\n", "a\nx\nc\n", 0), expected)
}

///|
test "unified diff with labels" {
  let expected = "--- a.txt\n+++ b.txt\n@@ -1 +1 @@\n-a\n+b\n"
  assert_eq(unified_diff_labeled("a\n", "b\n", "a.txt", "b.txt", 3), expected)
}

///|
test "large mostly-identical text (prefix/suffix trim)" {
  let old_lines : Array[String] = []
  for i in 0..<300 {
    old_lines.push("line \{i}")
  }
  let new_lines : Array[String] = []
  for i in 0..<300 {
    if i == 150 {
      new_lines.push("line changed")
    } else {
      new_lines.push("line \{i}")
    }
  }
  let edits = diff_tokens(old_lines, new_lines)
  assert_eq(stats(edits), { kept: 299, deleted: 1, inserted: 1, })
  assert_eq(reconstruct_old(edits), old_lines)
  assert_eq(reconstruct_new(edits), new_lines)
}

///|
test "1000-line mostly-identical text (prefix/suffix trim)" {
  let old_lines : Array[String] = []
  for i in 0..<1000 {
    old_lines.push("line \{i}")
  }
  let new_lines : Array[String] = []
  for i in 0..<1000 {
    if i == 777 {
      new_lines.push("line changed")
    } else {
      new_lines.push("line \{i}")
    }
  }
  let edits = diff_tokens(old_lines, new_lines)
  assert_eq(stats(edits), { kept: 999, deleted: 1, inserted: 1, })
  assert_eq(reconstruct_old(edits), old_lines)
  assert_eq(reconstruct_new(edits), new_lines)
}

///|
test "similarity of half-changed text" {
  let st = stats(diff_lines("a\nb\n", "a\nx\n"))
  // kept=1, old=2, new=2 -> 2*1/(2+2) = 0.5
  assert_eq(st.similarity(), 0.5)
}

///|
test "ignore whitespace differences" {
  // Indentation-only change: no edits, original lines kept.
  assert_eq(
    diff_lines_ignore_whitespace("a\n  b\nc\n", "a\nb\nc\n"),
    [Keep("a"), Keep("  b"), Keep("c")],
  )
  assert_eq(unified_diff_ignore_whitespace("a\n  b\nc\n", "a\nb\nc\n"), "")
  // Tabs vs spaces, and extra spaces between words: also unchanged.
  assert_eq(
    diff_lines_ignore_whitespace("a\n\tb\n", "a\n    b\n"),
    [Keep("a"), Keep("\tb")],
  )
  assert_eq(
    diff_lines_ignore_whitespace("a\nx  y\n", "a\nx y\n"),
    [Keep("a"), Keep("x  y")],
  )
  // A real change is still reported, with original lines preserved.
  assert_eq(
    diff_lines_ignore_whitespace("a\nb\n", "a\nx\n"),
    [Keep("a"), Delete("b"), Insert("x")],
  )
  let expected = "--- old\n" +
    "+++ new\n" +
    "@@ -1,3 +1,3 @@\n" +
    " a\n" +
    "-  b\n" +
    "+  x\n" +
    " c\n"
  assert_eq(
    unified_diff_ignore_whitespace("a\n  b\nc\n", "a\n  x\nc\n"),
    expected,
  )
  // Reconstruction still works on the whitespace-insensitive script.
  let edits = diff_lines_ignore_whitespace("a\n  b\nc\n", "a\nb\nc\n")
  assert_eq(reconstruct_old(edits), ["a", "  b", "c"])
  assert_eq(reconstruct_new(edits), ["a", "  b", "c"])
}
