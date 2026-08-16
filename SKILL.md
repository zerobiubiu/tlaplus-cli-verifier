---
name: tlaplus-cli-verifier
description: 面向所有编程语言、项目、算法、Plan、Agent workflow、状态机与自然语言执行设计的通用形式化逻辑验证 Skill。当正确性取决于状态、状态转换、分支、循环、并发、顺序、重试、回滚、资源竞争、终止或其他可形式化执行行为，且普通推理不足以高置信确认时，使用 TLA 的状态转换与时序逻辑思想建立 TLA+ specification，并通过内置官方 tla2tools.jar 以 Java CLI 运行 SANY/TLC。基于 tlaplus/AgentSkills 的建模方法，但不使用 MCP。
---

# TLA+ CLI Formal Logic Verification

## 最高原则：通用执行逻辑验证层

本 Skill 是**语言无关（Language-Agnostic）且项目无关（Project-Agnostic）**的复杂执行逻辑升级验证层，不属于 Rust、JavaScript、Java 或任何特定语言。

触发依据是**逻辑结构及验证需要**，不是文件扩展名、编程语言、框架或技术栈。

当 Agent 面对一个“逻辑究竟能否按要求运行”的问题，而普通自然语言推理、代码阅读或局部测试不足以高置信确认时：

1. 将影响目标正确性的执行语义表示为状态、状态转换、guard/precondition、分支、并发关系与时序性质；
2. 使用 TLA/TLA+ 的状态转换与时序逻辑思想建立可执行形式模型；
3. 使用 TLC 实际探索相关可达状态空间并检查性质；
4. 使用 counterexample 反驳错误逻辑；
5. TLC 通过后仍必须审查“原逻辑 ↔ TLA+ 模型”的对应关系，再决定结论强度。

**流程图不是验证依据，也不要求生成流程图。** 本 Skill 将“把执行逻辑展开后检查是否走得通”的思想提升为可机器执行的形式模型检查。

本 Skill 验证的是**行为语义**，不是逐行、逐指令或逐机器状态复制源码。对于影响目标性质的状态、分支、失败路径、并发交错和终止条件，应保持语义对应；与目标性质无关的日志、内存布局、格式化、性能优化等实现细节应抽象掉。

## 与 `tlaplus/AgentSkills` 的关系

本 Skill 是 `tlaplus/AgentSkills` 的 CLI 二次封装，并扩展为通用逻辑验证入口。

**禁止依赖 `tlaplus_mcp_*`、VS Code/Cursor MCP 或 Toolbox。** 验证必须调用本 Skill 内置的 `tools/tla2tools.jar`，除非用户明确要求切换实现。

核心职责：

1. 判断问题是否适合升级为 TLA+/TLC 验证；
2. 把待验证执行逻辑抽象为可执行 TLA+ specification；
3. 审查“原逻辑 ↔ 形式模型”的对应关系；
4. 用 SANY/TLC CLI 实际执行验证；
5. 对 counterexample 做根因分类并迭代；
6. 只有满足验证契约时才允许报告通过。

## 何时使用

### 应升级到 TLA+/TLC 的典型情况

当问题的正确性依赖以下一项或多项，并且普通推理不足以高置信判断时使用：

- 状态与状态转换；
- 多分支和条件组合；
- 循环、retry、rollback、recovery；
- 并发、交错执行、先后约束；
- 锁、ownership、资源竞争；
- deadlock、livelock、starvation；
- “最终必须发生”的 progress/termination；
- 多 Agent / 多任务 workflow；
- 协议、调度器、Plan、状态机；
- 尚未实现的自然语言执行设计；
- 用户明确要求 TLA+/TLC 形式验证。

输入可以来自任何编程语言或技术栈，例如 Rust、C、C++、C#、Java、Kotlin、Go、Python、JavaScript、TypeScript、Shell 等，也可以完全没有源码。

### 不应机械使用 TLA+ 的情况

TLA+/TLC 是**复杂执行逻辑不确定性**的升级验证层，不是所有“验证”问题的统一替代品。

以下问题通常优先使用更贴切的工具，除非其核心同时涉及状态/时序逻辑：

- 简单纯算术或无状态局部表达式；
- 单个函数的普通输入输出测试；
- 精确内存安全、越界、位级语义；
- 可直接由类型系统、编译器、静态分析、SMT、property-based testing 或实现级 model checker 更准确解决的问题；
- 与执行状态和时序无关的格式、样式、文案问题。

## 四类验证目标

每次建模前必须明确实际在验证哪一类问题。一个任务可以同时包含多类。

### 1. FEASIBILITY — 可行性 / 可达性

问题：**目标状态是否存在合法执行路径可以到达？**

用于回答“这个流程有没有办法跑到目标”“某个恢复路径是否真的可达”等问题。

注意：仅证明“存在一条成功路径”**不能**证明整体逻辑正确。

### 2. SAFETY — 安全性

问题：**所有相关合法执行过程中，坏事是否都不会发生？**

典型形式：

- 不进入非法状态；
- DONE 之前必须已验证；
- 两个参与者不能同时持有同一个独占资源；
- retry 次数不超过允许边界。

优先通过 invariant / safety property 表达。

### 3. LIVENESS — 活性 / 进展 / 终止

问题：**在声明的合理条件和 fairness 假设下，好事是否最终会发生，系统是否可能永远卡住？**

用于检查：

- deadlock；
- livelock；
- starvation；
- 无限 retry/revise；
- EXECUTING 后是否最终 DONE/BLOCKED；
- recovery 是否最终取得进展。

“存在环”本身不是错误；真正需要验证的是环是否允许产生不符合 progress/liveness 的无限行为。

### 4. CORRESPONDENCE — 模型对应性

问题：**TLA+ 模型是否忠实表达了原始代码、Plan、算法或自然语言逻辑中影响目标性质的行为语义？**

TLC 只能验证收到的模型。模型写错时，TLC 可以正确地对错误模型返回 PASS。因此 CORRESPONDENCE 是从 `MODEL_VERIFIED` 升级到 `LOGIC_SUPPORTED` 的必要条件。

## 工具定位

运行时只依赖：

```text
java >= 11
```

JAR 已随 Skill 内置：

```text
tools/tla2tools.jar
```

### Linux / WSL / macOS

```bash
<skill-dir>/scripts/tla.sh check <Spec.tla> [TLC参数...]
<skill-dir>/scripts/tla.sh parse <Spec.tla>
```

### Windows PowerShell

```powershell
& <skill-dir>\scripts\tla.ps1 check <Spec.tla> [TLC参数...]
& <skill-dir>\scripts\tla.ps1 parse <Spec.tla>
```

`check` 的核心等价命令是：

```bash
java -XX:+UseParallelGC -jar <skill-dir>/tools/tla2tools.jar [TLC参数...] Spec.tla
```

不得通过 MCP 替代上述 CLI，除非用户明确要求切换实现。

## 强制工作流

### Phase 0 — Applicability Gate：判断是否适合 TLA+

先判断问题是否可以合理表示为：

```text
状态 + 状态转换 + 前置条件 + 正确性性质
```

如果问题更适合其它专用验证手段，使用更贴切的工具；不要为了使用本 Skill 而强行形式化。

若适合，继续执行，并明确本次要验证的目标类型：

```text
FEASIBILITY / SAFETY / LIVENESS / CORRESPONDENCE
```

### Phase 1 — 确定验证命题

先明确：

- 要证明/反驳的具体逻辑是什么；
- 什么状态算成功、失败、阻塞；
- 目标是否需要可达（Feasibility）；
- 哪些行为绝对不能发生（Safety）；
- 哪些行为最终必须发生（Liveness/Progress）；
- fairness/环境假设是什么；
- 哪些输入/规模需要有限化。

**不要把“存在一条能成功的执行路径”误当成“逻辑整体正确”。**

如果关键定义缺失且无法从代码/上下文确定，fail-closed，输出 `INCONCLUSIVE`，不要自行虚构。

### Phase 2 — 理解原逻辑

按需读取 `references/modeling-guide.md`。

识别：

- mutable state；
- state transition；
- guards / preconditions；
- atomic boundary；
- branch / retry / rollback / failure path；
- concurrency / ordering / shared resources；
- terminal state；
- progress / termination condition；
- 环境输入和 nondeterminism；
- 会影响目标性质的异常路径。

### Phase 3 — 建立行为语义映射

在写 TLA+ 前维护映射：

```text
原逻辑元素 -> TLA+ variable/action/property/assumption
```

映射要求：

- 任何会影响目标性质的关键路径都必须有映射；
- guard、retry limit、rollback、错误分支等边界必须保留；
- 并发逻辑不得因为建模方便而错误串行化；
- 原子性必须与真实语义一致；
- 不要逐指令复刻；只抽象掉**不会改变目标性质**的实现细节。

这里追求的是**行为语义对应**，不是源码文本对应。

### Phase 4 — 写 TLA+ 与 CFG

通常创建独立工作目录：

```text
.formal/tla/<case>/
  Model.tla
  Model.cfg
```

至少考虑：

- `VARIABLES`
- `vars`
- `Init`
- `Next`
- `Spec`
- `TypeOK`
- 目标 reachability/feasibility 表达；
- Safety invariants；
- 需要时的 temporal/liveness properties；
- 必要且有依据的 fairness。

模型必须有限到 TLC 可以完成，同时有限化不能删除关键行为类别或改变被验证命题。

### Phase 5 — CLI 解析

推荐先执行：

```bash
<skill-dir>/scripts/tla.sh parse .formal/tla/<case>/Model.tla
```

解析失败必须修复，不能继续宣布验证结果。

### Phase 6 — TLC 模型检查

执行：

```bash
<skill-dir>/scripts/tla.sh check .formal/tla/<case>/Model.tla
```

需要并行时可显式增加：

```bash
... check Model.tla -workers auto
```

必须让 TLC 真正检查本次声明的 FEASIBILITY / SAFETY / LIVENESS 性质；不能只验证 `TypeOK` 就声称业务逻辑成立。

注意：不要把 `simulate` 的无错误结果当成正式 PASS。

### Phase 7 — 处理结果

#### TLC 找到 counterexample

分类：

1. **LOGIC_BUG**：反例对应原逻辑真实可发生路径；
2. **MODEL_BUG**：TLA+ 错误表达原逻辑；
3. **PROPERTY_BUG**：性质本身表达错误；
4. **BOUNDARY_BUG**：有限化/假设改变了语义。

如果反例可映射回原始逻辑，应优先把它作为具体证据说明逻辑缺陷，而不是只报告“验证失败”。

修复后重新执行 Phase 3–6。

**禁止为了通过而删除、弱化或绕过失败性质。**

#### TLC 完成且没有错误

先执行 Phase 8，不能立刻宣布原代码、项目或设计正确。

### Phase 8 — CORRESPONDENCE 映射复核

按照 `references/verification-contract.md` 重新核对：

- 所有关键状态和分支是否被建模；
- guards 是否与原逻辑一致；
- 原子性是否一致；
- retry/rollback/failure 是否遗漏；
- concurrency interleaving 是否被错误串行化；
- 环境 nondeterminism 是否被错误消除；
- fairness 假设是否有真实依据；
- finite bounds 是否改变被验证命题；
- 被检查 property 是否真的对应用户要确认的问题。

只有映射复核通过，才可以给出 `LOGIC_SUPPORTED`。

## 结果等级

最终明确使用下列状态之一：

- `NOT_APPLICABLE`：问题不适合用 TLA+/TLC 作为主要验证手段；
- `MODEL_INVALID`：TLA+ 规格无法有效解析/检查；
- `COUNTEREXAMPLE_FOUND`：TLC 找到违反性质的执行轨迹；
- `INCONCLUSIVE`：模型、边界、对应关系或验证执行不足以得出结论；
- `MODEL_VERIFIED`：当前有限形式模型在声明性质下完成 TLC 检查且未发现违反；
- `LOGIC_SUPPORTED`：`MODEL_VERIFIED` 且 CORRESPONDENCE 复核通过，原逻辑在声明假设与模型边界内获得形式化支持。

不要使用“100% 证明代码正确”“整个项目已经形式证明”等超出 TLC/model correspondence 能力范围的表述。

## 已有 TLA+ 的安全修改

如果任务是新增变量或拆分 Action，读取：

```text
references/editing-guide.md
```

修改完成后仍必须运行 `parse` + `check`。

## 资源

按需加载，而不是全部塞入上下文：

- `references/modeling-guide.md`：从任意代码/逻辑建立行为语义模型；
- `references/verification-contract.md`：四类验证目标、PASS/Fail-closed/结论边界；
- `references/editing-guide.md`：add-variable / split-action；
- `references/cli-reference.md`：CLI 细节；
- `examples/SimpleWorkflow.tla` + `.cfg`：最小可运行示例。

## 禁止事项

- 不把本 Skill 理解为 Rust 或任何单一语言专用 Skill；
- 不按文件类型决定是否触发，应按逻辑结构与验证需要决定；
- 不调用 `tlaplus_mcp_*`；
- 不要求 VS Code/Cursor 常驻；
- 不把流程图作为验证依据；
- 不只做自然语言审查而跳过 TLC；
- 不把“存在成功路径”当作整体正确；
- 不把 simulation 当 exhaustive model checking；
- 不因状态空间过大而静默缩小模型；
- 不为了制造绿色结果删除/弱化 property、invariant、fairness 或关键分支；
- 不在模型与原逻辑映射存在关键不确定性时宣称通过；
- 不逐机器指令复刻导致无意义的状态爆炸；
- 不在更合适的专用验证工具明显可用时机械强制 TLA+。
