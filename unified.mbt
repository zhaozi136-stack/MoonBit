///|
/// Format one hunk range the way GNU diff does:
/// a count of 1 is written as just the start line.
fn format_range(start : Int32, count : Int32) -> String {
  if count == 1 {
    "\{start}"
  } else {
    "\{start},\{count}"
  }
}

///|
/// Render an edit script as a unified diff with `ctx` context lines.
///
/// Returns an empty string when there are no changes.
/// Hunks whose context windows would overlap (or touch) are merged.
fn unified_impl(
  edits : Array[Edit],
  ctx : Int32,
  old_label : String,
  new_label : String,
) -> String {
  // Positions of the change (non-Keep) steps inside `edits`.
  let changes : Array[Int32] = []
  for i in 0..<edits.length() {
    match edits[i] {
      Keep(_) => ()
      _ => changes.push(i)
    }
  }
  if changes.length() == 0 {
    return ""
  }
  // Old/new line index consumed before each edit step.
  let old_before : Array[Int32] = []
  let new_before : Array[Int32] = []
  {
    let mut o = 0
    let mut n = 0
    for e in edits {
      old_before.push(o)
      new_before.push(n)
      match e {
        Keep(_) => {
          o = o + 1
          n = n + 1
        }
        Delete(_) => o = o + 1
        Insert(_) => n = n + 1
      }
    }
  }
  let mut out = "--- " + old_label + "\n+++ " + new_label + "\n"
  let mut ci = 0
  while ci < changes.length() {
    // Grow one hunk starting at change `ci`.
    let first_change = changes[ci]
    let mut last_change = first_change
    let mut cj = ci
    while cj + 1 < changes.length() &&
          changes[cj + 1] - last_change - 1 <= 2 * ctx {
      cj = cj + 1
      last_change = changes[cj]
    }
    ci = cj + 1
    let hunk_lo = if first_change - ctx > 0 { first_change - ctx } else { 0 }
    let hunk_hi = if last_change + ctx < edits.length() - 1 {
      last_change + ctx
    } else {
      edits.length() - 1
    }
    // Count old/new lines inside the hunk.
    let mut old_count = 0
    let mut new_count = 0
    for i in hunk_lo..<=hunk_hi {
      match edits[i] {
        Keep(_) => {
          old_count = old_count + 1
          new_count = new_count + 1
        }
        Delete(_) => old_count = old_count + 1
        Insert(_) => new_count = new_count + 1
      }
    }
    let old_start = if old_count == 0 {
      old_before[hunk_lo]
    } else {
      old_before[hunk_lo] + 1
    }
    let new_start = if new_count == 0 {
      new_before[hunk_lo]
    } else {
      new_before[hunk_lo] + 1
    }
    out = out +
      "@@ -" +
      format_range(old_start, old_count) +
      " +" +
      format_range(new_start, new_count) +
      " @@\n"
    for i in hunk_lo..<=hunk_hi {
      match edits[i] {
        Keep(x) => out = out + " " + x + "\n"
        Delete(x) => out = out + "-" + x + "\n"
        Insert(x) => out = out + "+" + x + "\n"
      }
    }
  }
  out
}

///|
/// Render the difference between two texts in unified diff format,
/// with 3 lines of context around each change (like `diff -u`).
///
/// Returns an empty string when the texts are identical.
pub fn unified_diff(old_text : String, new_text : String) -> String {
  let edits = diff_lines(old_text, new_text)
  unified_impl(edits, 3, "old", "new")
}

///|
/// Like `unified_diff`, but with a caller-chosen number of context lines.
/// `context = 0` shows only the changed lines themselves.
pub fn unified_diff_with_context(
  old_text : String,
  new_text : String,
  context : Int32,
) -> String {
  let edits = diff_lines(old_text, new_text)
  unified_impl(edits, context, "old", "new")
}

///|
/// Like `unified_diff_with_context`, but the `---` / `+++` header lines
/// carry caller-chosen labels (typically file names).
pub fn unified_diff_labeled(
  old_text : String,
  new_text : String,
  old_label : String,
  new_label : String,
  context : Int32,
) -> String {
  let edits = diff_lines(old_text, new_text)
  unified_impl(edits, context, old_label, new_label)
}

///|
/// Like `unified_diff`, but lines that differ only in whitespace are
/// treated as unchanged (see `diff_lines_ignore_whitespace`).
/// Returns an empty string when the texts differ only in whitespace.
pub fn unified_diff_ignore_whitespace(
  old_text : String,
  new_text : String,
) -> String {
  let edits = diff_lines_ignore_whitespace(old_text, new_text)
  unified_impl(edits, 3, "old", "new")
}

///|
/// Like `unified_diff_labeled`, but lines that differ only in whitespace
/// are treated as unchanged.
pub fn unified_diff_labeled_ignore_whitespace(
  old_text : String,
  new_text : String,
  old_label : String,
  new_label : String,
  context : Int32,
) -> String {
  let edits = diff_lines_ignore_whitespace(old_text, new_text)
  unified_impl(edits, context, old_label, new_label)
}
