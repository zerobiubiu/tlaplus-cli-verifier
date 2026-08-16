# CLI 参考

本 Skill 不依赖 MCP、VS Code/Cursor 扩展或 TLA+ Toolbox。唯一运行时依赖是 `java`。

## 推荐入口

Linux / WSL / macOS：

```bash
<skill-dir>/scripts/tla.sh check <Spec.tla> [TLC 参数...]
```

Windows PowerShell：

```powershell
& <skill-dir>\scripts\tla.ps1 check <Spec.tla> [TLC 参数...]
```

`check` 会切换到规格文件所在目录，然后执行：

```bash
java -XX:+UseParallelGC -jar <skill-dir>/tools/tla2tools.jar [TLC 参数...] Spec.tla
```

因此同目录的 `Spec.cfg` 会被 TLC 自动发现。

## 子命令

- `check`：穷尽模型检查。正式结论应以此为主。
- `parse`：调用 `tla2sany.SANY` 做解析/语义检查。
- `simulate`：随机模拟，用于快速找 bug；不能把“模拟未发现问题”当成证明。
- `pcal`：调用 PlusCal translator。
- `tlc-help` / `sany-help`：查看内置官方工具帮助。

## 退出码

TLC 在错误或性质违反时返回非零退出码。Agent 必须把非零退出码视为失败，不能仅凭日志中某个成功片段判断 PASS。

## 工作目录

所有模型相关临时文件建议放项目内独立目录，例如 `.formal/tla/<case>/`，避免污染源码目录。TLC 产生的状态/元数据目录可在验证结束后按项目规则清理。
