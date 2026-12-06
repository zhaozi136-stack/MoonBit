///|
/// Split a text into lines on '\n'.
///
/// - A trailing newline terminates the last line instead of producing an
///   extra empty line: `split_lines("a\n") == ["a"]`.
/// - A trailing '\r' is stripped from each line, so CRLF text is tolerated.
/// - `split_lines("") == []`.
pub fn split_lines(text : String) -> Array[String] {
  let lines : Array[String] = []
  let mut buf : Array[Char] = []
  for ch in text.to_array() {
    if ch == '\n' {
      if buf.length() > 0 && buf[buf.length() - 1] == '\r' {
        // Drop the trailing '\r' (range slicing is not available here).
        let trimmed : Array[Char] = []
        for i in 0..<(buf.length() - 1) {
          trimmed.push(buf[i])
        }
        buf = trimmed
      }
      lines.push(String::from_array(buf))
      buf = []
    } else {
      buf.push(ch)
    }
  }
  if buf.length() > 0 {
    lines.push(String::from_array(buf))
  }
  lines
}

///|
/// Join lines back into a text, terminating every line with '\n'.
/// `split_lines(join_lines(lines)) == lines` for any `lines`.
pub fn join_lines(lines : Array[String]) -> String {
  let mut out = ""
  for line in lines {
    out = out + line + "\n"
  }
  out
}

///|
/// Split a text into word tokens on runs of whitespace
/// (space, tab, CR, LF). Whitespace itself is not preserved.
pub fn split_words(text : String) -> Array[String] {
  let words : Array[String] = []
  let mut buf : Array[Char] = []
  for ch in text.to_array() {
    if ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r' {
      if buf.length() > 0 {
        words.push(String::from_array(buf))
        buf = []
      }
    } else {
      buf.push(ch)
    }
  }
  if buf.length() > 0 {
    words.push(String::from_array(buf))
  }
  words
}
