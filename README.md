# moondiff

一个用 MoonBit 编写的文本 Diff 库：基于经典的 **Myers O(ND) 算法**计算最短编辑脚本，
支持**行级**与**词级**两种粒度，提供 **unified diff** 格式输出、编辑脚本重构（打补丁）
与相似度统计。

> moondiff is a text diff library for MoonBit, built on the Myers O(ND) algorithm,
> with line/word level diffs, unified diff output and patch reconstruction.

本项目为 **2026 MoonBit 黑客松 12 月赛季**参赛作品。

## 功能一览

- `diff_lines(old, new)`：按行比较两段文本，返回编辑脚本（`Keep` / `Delete` / `Insert`）。
- `diff_words(old, new)`：按词比较，适合句子、段落级修订展示。
- `diff_tokens(old, new)`：对任意字符串序列求最短编辑脚本（核心入口）。
  内置公共前后缀裁剪：大文本只有少量改动时，Myers 搜索只作用于中间差异部分。
- `unified_diff(old, new)`：生成与 `diff -u` 相同风格的 unified diff
  （hunk 合并、`,1` 省略等细节与 GNU diff 对齐）；另有
  `unified_diff_with_context`（自定义上下文行数）和
  `unified_diff_labeled`（自定义 `---` / `+++` 文件标签）。
- `apply_edits(edits)` / `reconstruct_old` / `reconstruct_new`：
  由编辑脚本重构原文或新文本，可用于校验与打补丁。
- `stats(edits)`：统计保留 / 删除 / 新增行数，并提供
  `similarity()` 相似度（`2 * kept / (old_lines + new_lines)`，范围 0.0–1.0）。
- `format_word_diff(edits)`：把词级编辑脚本渲染成一行标记文本，
  删除词写作 `[-词-]`，新增词写作 `{+词+}`。

## 快速开始

需要 MoonBit 工具链（本项目在 moon 0.1.20261126 / moonc v1.0.0-rc1 下验证）。

```bash
# 运行演示（对两段内置示例文本做 diff）
moon run cmd/main

# 运行全部测试
moon test

# 类型检查
moon check
```

在其他 MoonBit 项目中使用（发布到 Mooncakes 后）：

```
moon add zhaozi136/moondiff
```

## API 示例

```moonbit nocheck
let edits = @moondiff.diff_lines("a\nb\nc\n", "a\nx\nc\n")
// edits == [Keep("a"), Delete("b"), Insert("x"), Keep("c")]

@moondiff.apply_edits(edits)        // == "a\nx\nc\n"
@moondiff.stats(edits)              // { kept: 2, deleted: 1, inserted: 1 }
@moondiff.stats(edits).similarity() // == 0.6666...

@moondiff.unified_diff("a\nb\nc\n", "a\nx\nc\n")
// ---
// --- old
// +++ new
// @@ -1,3 +1,3 @@
//  a
// -b
// +x
//  c

@moondiff.format_word_diff(
  @moondiff.diff_words("the quick brown fox", "the quick red fox jumps"),
)
// == "the quick [-brown-] {+red+} fox {+jumps+}"
```

## 演示输出

`moon run cmd/main` 的实际输出：

```
=== unified diff ===
--- old
+++ new
@@ -1,6 +1,7 @@
 moondiff 使用说明
 1. 打开文件
-2. 编辑内容
+2. 修改内容
 3. 保存文件
-4. 退出程序
-版本 0.1
+4. 运行测试
+5. 退出程序
+版本 0.2

=== stats ===
kept=3 deleted=3 inserted=4
similarity=0.46153846153846156
=== word diff ===
the quick [-brown-] {+red+} fox {+jumps+}
```

## 文件对比示例

`cmd/diff_files` 是一个文件对比命令行示例：传入两个文件路径，输出二者
的 unified diff，`---` / `+++` 行使用文件路径作为标签。

```bash
# 对比两个文件
moon run cmd/diff_files -- /tmp/df_old.txt /tmp/df_new.txt

# 不传参数时，对两段内置示例文本做 diff
moon run cmd/diff_files
```

`/tmp/df_old.txt` 内容为 `one` / `two` / `three`（每行一个），
`/tmp/df_new.txt` 内容为 `one` / `TWO` / `three` / `four`，实际输出：

```
--- /tmp/df_old.txt
+++ /tmp/df_new.txt
@@ -1,3 +1,4 @@
 one
-two
+TWO
 three
+four
```

## 项目结构

```
moon.mod                  模块元信息（zhaozi136/moondiff）
diff.mbt                  Edit 类型、Myers 算法、裁剪优化、重构与统计、词级 diff
unified.mbt               unified diff 渲染（hunk 切分/合并、上下文、标签）
text.mbt                  行/词切分等文本工具
moonbit-diff_wbtest.mbt   白盒测试（算法与格式的精确断言、随机一致性测试）
moonbit-diff_test.mbt     黑盒测试（以包使用者视角调用公共 API）
cmd/main/                 可运行演示程序
```

## 测试

共 19 个测试，覆盖：空文本、相同文本、纯插入、纯删除、替换、交错修改、
unified diff 的 hunk 切分与合并、零上下文、自定义标签、词级 diff、
300 行大文本单点修改（裁剪路径），以及 200 组随机样本的
“diff → 重构”往返一致性（确定性伪随机种子，结果可复现）。

```bash
moon test
# Total tests: 19, passed: 19, failed: 0.
```

## AI 使用说明

本项目在开发过程中使用了 AI 编程工具辅助编写代码、测试与文档
（赛事规则明确允许）。项目的目标选择、技术路线（Myers 算法选型、
模块划分、API 设计）与最终质量由参赛者本人把关并负责；
全部代码均可通过上述命令本地复现构建与测试。

## 许可证

Apache License 2.0，见 [LICENSE](LICENSE)。
