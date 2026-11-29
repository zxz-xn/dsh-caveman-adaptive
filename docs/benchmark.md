# 开/关对比实验（6 类任务）

方法：同一模型、同一题目，唯一变量是声音（normal vs caveman），两版独立生成后计数。

计数口径：tiktoken `o200k_base`，另附字符数与 `chars/4` 启发式对照。

![Tokenizer comparison](assets/token-comparison.svg)

| 任务 | Normal tok | Caveman tok | 省 % |
|---|---:|---:|---:|
| P1 概念解释（数据库索引） | 311 | 46 | 85.2% |
| P2 操作步骤（查/杀 80 端口） | 204 | 62 | 69.6% |
| P3 代码修复（越界 bug） | 182 | 111 | 39.0% |
| P4 报错排查（No module requests） | 199 | 67 | 66.3% |
| P5 对比总结（REST vs GraphQL） | 68 | 22 | 67.6% |
| P6 正式邮件（延期致歉） | 280 | 215 | 23.2% |
| **合计** | **1244** | **523** | **58.0%** |

三口径一致：字符省 55.0%，`o200k` 省 58.0%，`cl100k` 省 58.9%。

> 注：图与表共用同一份计数结果。图中 `to` 表示 `normal → caveman`。

## 关键事实：省下的不全是水

按「应有事实清单」逐项核对，normal 覆盖 31/31（100%），caveman 覆盖 23/31（约 74%）。缺失集中在：

- 端口排查：`sudo` 提示、如何从输出识别 PID、`kill` 与 `kill -9` 的风险区别；
- 概念解释：复杂度量级、适用范围、该在哪些列建索引；
- 报错排查：解释器路径检查（`sys.executable`）。

所以它是**有损压缩**。自适应三档把这些归入 N 档，把损失从「信息」转回「措辞」。

## 复现

```powershell
pip install tiktoken
# 用 benchmarks 下的两个答案文件，按 ## P1…P6 分节统计
python count.py
```
