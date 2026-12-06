///|
/// Compare two files and print their unified diff.
/// Run with `moon run cmd/diff_files -- <old-file> <new-file>`.
/// With no arguments, two built-in sample texts are compared instead.
async fn main {
  let args = @env.args()[1:]
  match args {
    [old_path, new_path] => {
      let old_text = @fs.read_text(old_path)
      let new_text = @fs.read_text(new_path)
      println(
        @lib.unified_diff_labeled(old_text, new_text, old_path, new_path, 3),
      )
    }
    [] => {
      let old_text = "alpha\nbeta\ngamma\n"
      let new_text = "alpha\nBETA\ngamma\ndelta\n"
      println(@lib.unified_diff(old_text, new_text))
    }
    _ => {
      println("usage: diff_files <old-file> <new-file>")
      @env.exit(1)
    }
  }
}
