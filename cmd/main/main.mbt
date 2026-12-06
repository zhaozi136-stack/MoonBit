///|
/// Demo entry point: diff two built-in sample texts and print the
/// unified diff plus summary statistics.
/// Run with `moon run cmd/main` from the project root.
fn main {
  let old_text = "moondiff 使用说明\n" +
    "1. 打开文件\n" +
    "2. 编辑内容\n" +
    "3. 保存文件\n" +
    "4. 退出程序\n" +
    "版本 0.1\n"
  let new_text = "moondiff 使用说明\n" +
    "1. 打开文件\n" +
    "2. 修改内容\n" +
    "3. 保存文件\n" +
    "4. 运行测试\n" +
    "5. 退出程序\n" +
    "版本 0.2\n"
  println("=== unified diff ===")
  println(@lib.unified_diff(old_text, new_text))
  let edits = @lib.diff_lines(old_text, new_text)
  let st = @lib.stats(edits)
  println("=== stats ===")
  println("kept=\{st.kept} deleted=\{st.deleted} inserted=\{st.inserted}")
  println("similarity=\{st.similarity()}")
  println("=== word diff ===")
  println(
    @lib.format_word_diff(
      @lib.diff_words("the quick brown fox", "the quick red fox jumps"),
    ),
  )
}
