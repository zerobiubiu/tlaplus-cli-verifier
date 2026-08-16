# 从任意代码/逻辑建立 TLA+ 行为模型

本指南二次封装自 `tlaplus/AgentSkills` 的 `tlaplus-from-source` 思路，并将 MCP 调用替换为本 Skill 的 CLI。它是**语言无关、项目无关**的：输入可以是任意语言源码，也可以是算法、Plan、工作流、状态机或尚未实现的自然语言执行设计。

## 1. 先判断问题是否适合状态/时序建模

TLA+/TLC 特别适合验证：

- 状态及状态转换；
- 分支、循环、重试、回滚；
- 并发、交错、顺序约束；
- deadlock/livelock/starvation；
- “最终必须发生”的 progress/termination；
- 协议和 workflow。

如果问题核心是位级精确语义、内存安全、纯数学求值或简单函数 I/O，优先考虑更贴切的工具，不要机械形式化。

## 2. 先理解行为，不要直接翻译语法

回答：

- 目标是什么？什么叫成功/失败/阻塞？
- 哪些实体会改变状态？
- 哪些数据会影响控制流？
- 哪些操作具有原子性？
- 哪些并发交错、顺序依赖、重试、回滚会影响正确性？
- 哪些行为最终必须取得进展？
- 环境可以怎样非确定地响应？

忽略与目标性质无关的日志、格式化、内存布局、分配细节和纯性能优化。

## 3. 明确四类验证目标

### FEASIBILITY

目标或恢复状态是否可达？

仅证明“存在一条成功路径”不能证明整体正确。

### SAFETY

是否所有相关执行都避免非法状态和禁止行为？

### LIVENESS

在合理 fairness/环境假设下，是否最终取得进展、终止或进入明确失败状态？是否可能 livelock/starve？

### CORRESPONDENCE

模型是否忠实表达原逻辑中影响上述性质的执行语义？

## 4. 建立形式化映射

至少记录：

| 原逻辑 | TLA+ |
|---|---|
| 状态枚举/阶段 | `state` / `pc` |
| 可变业务状态 | `VARIABLES` |
| 前置条件 | Action guard |
| 状态更新 | primed variable (`x'`) |
| 未变化状态 | `UNCHANGED` |
| 分支 | 多个 Action 或 disjunction |
| 并发参与者 | 有限集合 + per-entity state |
| 队列 | `Seq(...)` |
| 安全要求 | invariant / safety property |
| 最终进展 | liveness / leads-to / fairness |
| 环境选择 | nondeterministic Action/input |
| 原始假设 | constants / constraints / fairness assumption |

关键原则：

> **保持影响目标性质的行为语义对应，不逐行或逐机器指令复刻。**

“一比一”应该理解为关键状态、guard、分支、错误路径、原子边界、并发交错和终止条件的一致，而不是源码文本的一行对一个 Action。

## 5. 编写规格

典型骨架：

```tla
---------------------------- MODULE Model ----------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS ...
VARIABLES ...
vars == << ... >>

TypeOK == ...
Init == ...

ActionA ==
    /\ <guard>
    /\ x' = ...
    /\ UNCHANGED << ... >>

ActionB == ...

Next == ActionA \/ ActionB
Spec == Init /\ [][Next]_vars

Safety == ...
Liveness == ...
=====================================================================
```

所有 Action 中，每个状态变量都必须被明确更新（primed）或包含在 `UNCHANGED` 中。

## 6. 配置 TLC

典型 `.cfg`：

```text
SPECIFICATION Spec
INVARIANT TypeOK
INVARIANT Safety
PROPERTY Liveness
```

仅检查 `TypeOK` 不足以证明业务逻辑成立。应根据验证命题显式加入相应 Safety/Liveness/Reachability 检查。

如果终止状态按设计没有后继，不应通过关闭 deadlock 检查来掩盖真实死锁；应明确区分“合法终止”与“非法无后继”。必要时使用 stuttering 或专门的终态建模。

## 7. 有限化而不改变行为类别

TLC 需要可完成探索的有限模型。可以缩小：

- participant 数量；
- queue 长度；
- retry 上界；
- 输入域。

但不能为了让 TLC 跑完而删除会改变被验证性质的行为类别。例如不能把真实并发强行改成串行、删除失败分支、缩掉关键边界值。

## 8. CLI 验证闭环

先解析（可选但推荐）：

```bash
./scripts/tla.sh parse Model.tla
```

再正式检查：

```bash
./scripts/tla.sh check Model.tla
```

出现错误：

1. 保存完整 counterexample；
2. 对照原逻辑确认该路径是否真实可发生；
3. 若真实可发生，修原逻辑或设计；
4. 若模型错误，修模型；
5. 若 property/边界错误，修验证定义；
6. 不得删除/弱化性质来制造 PASS；
7. 重跑直到通过或明确 `INCONCLUSIVE`。

## 9. PASS 后必须做 CORRESPONDENCE 复核

再次检查：

- state/branch 是否完整；
- guard/边界值是否一致；
- atomicity 是否一致；
- retry/rollback/failure 是否遗漏；
- concurrency/nondeterminism 是否被错误简化；
- fairness 是否有依据；
- finite bounds 是否改变命题。

只有 TLC 完成且对应关系可信，才能从 `MODEL_VERIFIED` 升级到 `LOGIC_SUPPORTED`。

## 10. 建模粒度

优先把一次原子业务操作映射为一个 Action。只有当中间状态可被其它并发行为观察、打断或影响性质时，才拆成多个 Action。
