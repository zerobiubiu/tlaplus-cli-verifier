# 验证契约

## 核心定位

TLA+/TLC 是所有语言和项目都可使用的**复杂执行逻辑升级验证层**。它不是 Rust 专用，也不是所有验证问题的替代品。

当一个问题可以合理表示成“状态 + 状态转换 + 前置条件 + 正确性性质”，并且普通推理不足以高置信确认时，才应升级到本 Skill。

## 四类验证目标

### FEASIBILITY

验证目标/恢复/终止状态是否存在合法可达路径。

注意：`∃ success path` 只说明“至少有一种走法成功”，不能推出“所有允许执行都正确”。

### SAFETY

验证所有相关可达执行中是否始终避免非法状态或禁止行为。

### LIVENESS

验证在明确的 fairness/环境假设下，系统是否最终取得进展、终止或进入允许的失败/阻塞状态，并排除目标性质禁止的 livelock/starvation。

### CORRESPONDENCE

验证形式模型是否忠实表达原始代码、算法、Plan、workflow 或自然语言设计中影响目标性质的行为语义。

## PASS 的准确含义

TLC PASS 只说明：在当前 TLA+ specification、配置、有限模型边界、假设以及实际被检查的性质下，TLC 完成检查且没有发现违反行为。

不得把 TLC PASS 直接等价为“原始代码/项目绝对正确”。还必须检查模型与原逻辑之间的对应关系。

## 强制阶段

1. **Applicability**：确认问题适合状态/时序模型；否则 `NOT_APPLICABLE`。
2. **验证命题**：明确 FEASIBILITY / SAFETY / LIVENESS / CORRESPONDENCE 中实际要验证的内容。
3. **语义抽取**：识别影响目标性质的状态、输入、前置条件、分支、循环、并发、失败路径和终止条件。
4. **映射审查**：建立“原逻辑元素 → TLA+ variable/action/property/assumption”的映射；任何关键分支缺失都必须阻塞结论。
5. **有限化**：为 TLC 提供可穷尽的有限域。缩小规模不能删除会改变目标性质的行为类别。
6. **静态可接受性**：至少让 TLC/SANY 成功解析规格。
7. **模型检查**：实际运行 `check`；不能只检查 `TypeOK` 而忽略业务性质。
8. **反例处理**：出现 counterexample 时，先判断是原逻辑缺陷、模型错误、property 错误还是边界错误；不得为了 PASS 弱化性质。
9. **最终对应复核**：再次检查形式模型是否仍与原逻辑对应，然后才能输出最终结论。

## Fail-closed 条件

遇到以下任一情况，不得宣布逻辑可行：

- 无法确定关键前置条件或输入域；
- 原逻辑存在无法可靠抽象的关键动态行为；
- 关键状态/分支/失败路径未映射；
- 只证明存在一条成功路径，却没有验证问题真正要求的 Safety/Liveness；
- TLC 因状态空间、资源、超时或工具错误未完成；
- 只运行 simulation，没有完成所需 model checking；
- liveness 依赖 fairness，但 fairness 假设没有来自原逻辑的依据；
- 为使模型有限而做的边界改变了被验证性质；
- 并发被错误串行化或环境 nondeterminism 被错误删除；
- TLC PASS 后仍无法确认模型与原逻辑的关键对应关系。

## 终止与循环

“存在环”不是错误。要验证的是：

- 是否存在不允许的 deadlock；
- 是否存在违反 progress/liveness 的无限行为；
- retry/rollback 是否有明确上界或可证明的进展度量；
- 终态是否可达；
- 在所声明 fairness 假设下是否最终取得要求的进展。

## 反例的证据强度

如果 TLC 找到 counterexample，并且该 trace 可以映射回原逻辑中真实可发生的路径，则它是原逻辑存在缺陷的强证据。

如果 trace 不能映射回原逻辑，应优先检查模型、property 或有限化边界，而不是直接修改实现。

## 结论等级

- `NOT_APPLICABLE`：问题不适合 TLA+/TLC 作为主要验证手段。
- `MODEL_INVALID`：规格无法解析、配置无效或模型自身不可接受。
- `COUNTEREXAMPLE_FOUND`：TLC 找到性质违反；需进一步分类根因。
- `INCONCLUSIVE`：验证未完成或模型对应关系不足。
- `MODEL_VERIFIED`：当前有限模型在声明性质与假设下完成 TLC 检查且未发现违反。
- `LOGIC_SUPPORTED`：`MODEL_VERIFIED` 且 CORRESPONDENCE 审查没有发现关键遗漏。仍不等同于实现级绝对形式证明。
