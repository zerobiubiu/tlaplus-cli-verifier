# tlaplus-cli-verifier

面向 Agent/OMP 的**通用、语言无关、项目无关** TLA+ CLI 形式化执行逻辑验证 Skill。

当代码、算法、Plan、Agent workflow、状态机或自然语言执行设计的正确性依赖状态、分支、循环、并发、顺序、重试、回滚、资源竞争或终止条件，且普通推理不足以高置信确认时，本 Skill 将相关行为语义形式化为 TLA+，再通过官方 TLC CLI 实际执行验证。

核心验证维度：

- **FEASIBILITY**：目标是否可达；
- **SAFETY**：坏事是否始终不会发生；
- **LIVENESS**：系统是否最终取得进展、是否会 livelock/starve；
- **CORRESPONDENCE**：形式模型是否忠实表达原逻辑。

特点：

- 不绑定 Rust 或任何编程语言；
- 不要求生成流程图；
- 不依赖 MCP；
- 内置 `tla2tools.jar`；
- Java 11+；
- Linux/WSL/macOS Bash + Windows PowerShell wrapper；
- 基于并改写 `tlaplus/AgentSkills` 的建模方法；
- TLC PASS 后仍要求模型对应性复核，避免“错误模型得到正确 PASS”。

## 安装到 OMP

把整个 `tlaplus-cli-verifier` 目录复制到 OMP 能发现的 Agent Skills 目录；保持目录结构不变，尤其不要把 `tools/tla2tools.jar` 与 `SKILL.md` 分开。

安装后可以先手动验证：

```bash
./scripts/tla.sh java-version
./scripts/tla.sh check examples/SimpleWorkflow.tla
```

PowerShell：

```powershell
.\scripts\tla.ps1 java-version
.\scripts\tla.ps1 check examples\SimpleWorkflow.tla
```
