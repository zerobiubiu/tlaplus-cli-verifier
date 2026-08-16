# TLA+ 安全编辑规则

本指南吸收 `tlaplus-add-variable` 与 `tlaplus-split-action` 的核心约束。

## 新增变量

新增 `newVar` 时系统检查：

1. `VARIABLE(S)` 已声明；
2. `Init` 已初始化；
3. 所有不修改它的 Action 都在 `UNCHANGED` 中包含它；
4. `vars` tuple 已加入；
5. `TypeOK` 存在时已加入类型约束；
6. 所有条件分支/嵌套 disjunction 都检查过，不能只修改第一处 `UNCHANGED`。

修改后必须运行 CLI model check，不能只做文本搜索。

## 拆分 Action

只有当中间状态对正确性有意义时才拆分。拆分时：

1. 明确原 Action 的入口 pc/state、出口 pc/state、全部变量更新；
2. 创建唯一的中间 pc/state；
3. 第一段进入中间状态；第二段从中间状态进入原目标状态；
4. 重新计算两个 Action 的 `UNCHANGED`；
5. 更新 `PCStates` / `TypeOK` / `Next`；
6. 如果 fairness 引用了原 Action，重新审查 fairness，而不是机械复制；
7. 如果编号命名冲突，系统性重命名所有引用；
8. 最终用 TLC 验证行为是否符合预期。

## 语义保护

编辑形式模型时，优先保持原语义。任何会扩大/缩小可达行为集合的修改都必须明确说明，因为它可能改变验证结论。
