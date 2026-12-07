# Changelog

## 0.1.0

首个可用版本：MoonBit 文本 Diff 库，基于 Myers O(ND) 算法。

- `diff_lines` / `diff_words` / `diff_tokens`：行级、词级与任意字符串序列的
  最短编辑脚本，内置公共前后缀裁剪，大文本少量改动时只对中间差异部分
  运行 Myers 搜索。
- `unified_diff`：与 `diff -u` 相同风格的 unified diff 输出（hunk 合并、
  `,1` 省略等细节与 GNU diff 对齐）；另有 `unified_diff_with_context`
  （自定义上下文行数）与 `unified_diff_labeled`（自定义 `---` / `+++`
  文件标签）。
- `apply_edits` / `reconstruct_old` / `reconstruct_new`：由编辑脚本重构
  原文或新文本，可用于校验与打补丁。
- `stats` 与 `similarity()`：统计保留 / 删除 / 新增行数，相似度定义为
  `2 * kept / (old_lines + new_lines)`，范围 0.0–1.0。
- `format_word_diff`：把词级编辑脚本渲染成一行标记文本，删除词写作
  `[-词-]`，新增词写作 `{+词+}`。
- 可运行演示 `cmd/main`（`moon run cmd/main`），另有文件对比示例
  `cmd/diff_files`（`moon run cmd/diff_files -- <old-file> <new-file>`）。
- `diff_lines_ignore_whitespace` / `unified_diff_ignore_whitespace`：忽略
  空白差异的行级 diff（仅缩进或词间空格不同视为未改动，输出仍保留
  原始行）；`cmd/diff_files` 增加 `-w` 开关。
- 测试 22 个，全部通过（`moon test`），覆盖空文本、相同文本、纯插入 /
  纯删除、替换、交错修改、hunk 切分与合并、零上下文、自定义标签、
  词级 diff 边界用例、300 行大文本单点修改，以及 200 组随机样本的
  “diff → 重构”往返一致性。
