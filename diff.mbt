///|
/// A single edit step transforming the old sequence into the new sequence.
///
/// - `Keep(x)`: `x` appears in both sequences, unchanged.
/// - `Delete(x)`: `x` is removed from the old sequence.
/// - `Insert(x)`: `x` is inserted to produce the new sequence.
#derive(Eq, Debug)
pub enum Edit {
  Keep(String)
  Delete(String)
  Insert(String)
}

///|
/// The classic Myers O(ND) greedy algorithm.
///
/// Returns a shortest edit script transforming `a` into `b`.
/// Runs in O((N+M) * D) time and O(D) trace memory per step,
/// where D is the length of the shortest edit script.
fn myers_edits(a : Array[String], b : Array[String]) -> Array[Edit] {
  let n = a.length()
  let m = b.length()
  let edits : Array[Edit] = []
  if n == 0 {
    for x in b {
      edits.push(Insert(x))
    }
    return edits
  }
  if m == 0 {
    for x in a {
      edits.push(Delete(x))
    }
    return edits
  }
  let max = n + m
  let offset = max
  let width = 2 * max + 1
  let v : Array[Int32] = []
  for _ in 0..<width {
    v.push(0)
  }
  // trace[d] is a snapshot of V taken before the iteration for distance d.
  let trace : Array[Array[Int32]] = []
  let mut d_final = 0
  let mut found = false
  for d in 0..<=max {
    trace.push(v.copy())
    let mut k = -d
    while k <= d {
      let mut x : Int32 = 0
      if k == -d || (k != d && v[k - 1 + offset] < v[k + 1 + offset]) {
        // Move down: insertion.
        x = v[k + 1 + offset]
      } else {
        // Move right: deletion.
        x = v[k - 1 + offset] + 1
      }
      let mut y = x - k
      while x < n && y < m && a[x] == b[y] {
        x = x + 1
        y = y + 1
      }
      v[k + offset] = x
      if x >= n && y >= m {
        d_final = d
        found = true
        break
      }
      k = k + 2
    }
    if found {
      break
    }
  }
  // Backtrack through the trace to recover one shortest edit script.
  let rev : Array[Edit] = []
  let mut x = n
  let mut y = m
  let mut d = d_final
  while d > 0 {
    let v_prev = trace[d]
    let k = x - y
    let prev_k = if k == -d ||
      (k != d && v_prev[k - 1 + offset] < v_prev[k + 1 + offset]) {
      k + 1 // The last step was an insertion.
    } else {
      k - 1 // The last step was a deletion.
    }
    let prev_x = v_prev[prev_k + offset]
    let prev_y = prev_x - prev_k
    while x > prev_x && y > prev_y {
      rev.push(Keep(a[x - 1]))
      x = x - 1
      y = y - 1
    }
    if x == prev_x {
      rev.push(Insert(b[y - 1]))
      y = y - 1
    } else {
      rev.push(Delete(a[x - 1]))
      x = x - 1
    }
    d = d - 1
  }
  while x > 0 && y > 0 {
    rev.push(Keep(a[x - 1]))
    x = x - 1
    y = y - 1
  }
  let mut i = rev.length() - 1
  while i >= 0 {
    edits.push(rev[i])
    i = i - 1
  }
  edits
}

///|
/// Compute a shortest edit script transforming sequence `old` into `new_`.
///
/// The common prefix and suffix are trimmed first (they can only ever be
/// `Keep` steps), so the Myers search runs on the differing middle part
/// only. This keeps large, mostly-identical inputs fast.
/// This is the core entry point; line- and word-level diffs build on it.
pub fn diff_tokens(old : Array[String], new_ : Array[String]) -> Array[Edit] {
  let n = old.length()
  let m = new_.length()
  let mut prefix = 0
  while prefix < n && prefix < m && old[prefix] == new_[prefix] {
    prefix = prefix + 1
  }
  let mut suffix = 0
  while suffix < n - prefix &&
        suffix < m - prefix &&
        old[n - 1 - suffix] == new_[m - 1 - suffix] {
    suffix = suffix + 1
  }
  let edits : Array[Edit] = []
  for i in 0..<prefix {
    edits.push(Keep(old[i]))
  }
  if prefix + suffix < n || prefix + suffix < m {
    let mid_old : Array[String] = []
    for i in prefix..<(n - suffix) {
      mid_old.push(old[i])
    }
    let mid_new : Array[String] = []
    for i in prefix..<(m - suffix) {
      mid_new.push(new_[i])
    }
    for e in myers_edits(mid_old, mid_new) {
      edits.push(e)
    }
  }
  for j in 0..<suffix {
    edits.push(Keep(old[n - suffix + j]))
  }
  edits
}

///|
/// Compute a shortest edit script between two texts, word by word.
/// Words are maximal runs of non-whitespace characters (see `split_words`).
pub fn diff_words(old_text : String, new_text : String) -> Array[Edit] {
  diff_tokens(split_words(old_text), split_words(new_text))
}

///|
/// Render a word-level edit script as a single line of marked-up text:
/// deleted words are wrapped in `[- ... -]`, inserted words in `{+ ... +}`,
/// and kept words are printed as-is. Tokens are joined with single spaces.
pub fn format_word_diff(edits : Array[Edit]) -> String {
  let parts : Array[String] = []
  for e in edits {
    match e {
      Keep(x) => parts.push(x)
      Delete(x) => parts.push("[-" + x + "-]")
      Insert(x) => parts.push("{+" + x + "+}")
    }
  }
  let mut out = ""
  for i in 0..<parts.length() {
    if i > 0 {
      out = out + " "
    }
    out = out + parts[i]
  }
  out
}

///|
/// Compute a shortest edit script between two texts, line by line.
pub fn diff_lines(old_text : String, new_text : String) -> Array[Edit] {
  diff_tokens(split_lines(old_text), split_lines(new_text))
}

///|
/// Normalize one line for whitespace-insensitive comparison:
/// drop leading/trailing whitespace and collapse each run of
/// whitespace to a single space. Only used for comparison;
/// reported edits always carry the original lines.
fn normalize_whitespace(line : String) -> String {
  let chars = line.to_array()
  let out : Array[Char] = []
  let mut started = false
  let mut pending_space = false
  for ch in chars {
    if ch == ' ' || ch == '\t' || ch == '\r' {
      if started {
        pending_space = true
      }
    } else {
      if pending_space {
        out.push(' ')
        pending_space = false
      }
      out.push(ch)
      started = true
    }
  }
  String::from_array(out)
}

///|
/// Compute a shortest edit script between two texts, line by line,
/// ignoring differences in whitespace: lines that differ only in
/// leading/trailing whitespace or in the amount of whitespace between
/// words are treated as unchanged. The reported edits always carry the
/// original lines, so the result can still be rendered or applied.
pub fn diff_lines_ignore_whitespace(
  old_text : String,
  new_text : String,
) -> Array[Edit] {
  let old_lines = split_lines(old_text)
  let new_lines = split_lines(new_text)
  let norm_old : Array[String] = []
  for l in old_lines {
    norm_old.push(normalize_whitespace(l))
  }
  let norm_new : Array[String] = []
  for l in new_lines {
    norm_new.push(normalize_whitespace(l))
  }
  let norm_edits = diff_tokens(norm_old, norm_new)
  // Map the normalized edit script back to the original lines.
  let edits : Array[Edit] = []
  let mut oi = 0
  let mut ni = 0
  for e in norm_edits {
    match e {
      Keep(_) => {
        edits.push(Keep(old_lines[oi]))
        oi = oi + 1
        ni = ni + 1
      }
      Delete(_) => {
        edits.push(Delete(old_lines[oi]))
        oi = oi + 1
      }
      Insert(_) => {
        edits.push(Insert(new_lines[ni]))
        ni = ni + 1
      }
    }
  }
  edits
}

///|
/// Reconstruct the old sequence from an edit script
/// (the `Keep` and `Delete` payloads, in order).
pub fn reconstruct_old(edits : Array[Edit]) -> Array[String] {
  let out : Array[String] = []
  for e in edits {
    match e {
      Keep(x) => out.push(x)
      Delete(x) => out.push(x)
      Insert(_) => ()
    }
  }
  out
}

///|
/// Reconstruct the new sequence from an edit script
/// (the `Keep` and `Insert` payloads, in order).
pub fn reconstruct_new(edits : Array[Edit]) -> Array[String] {
  let out : Array[String] = []
  for e in edits {
    match e {
      Keep(x) => out.push(x)
      Delete(_) => ()
      Insert(x) => out.push(x)
    }
  }
  out
}

///|
/// Apply an edit script to recover the new text.
/// `apply_edits(diff_lines(old, new)) == new` whenever `new` is empty or
/// every line of `new` is newline-terminated (see `join_lines`).
pub fn apply_edits(edits : Array[Edit]) -> String {
  join_lines(reconstruct_new(edits))
}

///|
/// Aggregate counts of an edit script.
#derive(Eq, Debug)
pub struct DiffStats {
  kept : Int32
  deleted : Int32
  inserted : Int32
}

///|
/// Count the `Keep` / `Delete` / `Insert` steps of an edit script.
pub fn stats(edits : Array[Edit]) -> DiffStats {
  let mut kept = 0
  let mut deleted = 0
  let mut inserted = 0
  for e in edits {
    match e {
      Keep(_) => kept = kept + 1
      Delete(_) => deleted = deleted + 1
      Insert(_) => inserted = inserted + 1
    }
  }
  { kept, deleted, inserted, }
}

///|
/// Number of lines in the old text described by these stats.
pub fn DiffStats::old_lines(self : DiffStats) -> Int32 {
  self.kept + self.deleted
}

///|
/// Number of lines in the new text described by these stats.
pub fn DiffStats::new_lines(self : DiffStats) -> Int32 {
  self.kept + self.inserted
}

///|
/// Similarity ratio in [0.0, 1.0]: `2 * kept / (old_lines + new_lines)`.
/// Two empty texts are defined as fully similar (1.0).
pub fn DiffStats::similarity(self : DiffStats) -> Double {
  let total = self.old_lines() + self.new_lines()
  if total == 0 {
    1.0
  } else {
    2.0 * self.kept.to_double() / total.to_double()
  }
}
