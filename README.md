# 33 Pipeline 性能与最佳实践

## 官方核心建议

Pipeline 主要负责流程编排，不应成为一个承载大量业务计算的 Groovy 程序。Jenkins Pipeline 具有 CPS 持久化机制，每个 Step 都会带来调度、日志和状态保存开销；大量循环、巨大对象和频繁小 Step 会增加 Controller 压力。

## 推荐边界

```text
Jenkinsfile：阶段、条件、凭据边界、审批、结果处理
仓库脚本：编译、测试、扫描、文件转换和业务命令
Shared Library：跨项目统一流程和安全标准
外部平台：制品、漏洞、日志、通知和发布状态
```

## 具体做法

- 多个相关 Shell 命令合并成一个 `sh`/`bat`，减少 Step 数量。
- 大文件在 Agent 上处理，只返回摘要、退出码和必要元数据。
- HTTP 请求尽量从 Agent 发起，不要让 Controller 充当构建客户端。
- 把复杂脚本放到 Git 仓库，使用单元测试和代码评审管理。
- 对 Groovy 逻辑做输入校验，避免 `script {}` 里隐藏安全门禁。
- 使用明确退出码区分成功、失败和不稳定，不要用 `|| true` 掩盖风险。

## CPS 常见陷阱

- 在 Groovy 循环中对大量文件逐个调用 `sh`。
- 把完整 JSON、SBOM 或日志读到 Pipeline 变量长期保存。
- 使用不适合 Pipeline 持久化的普通 Java/Groovy API。
- 在控制器上执行大量网络请求或文件解析。

## 练习任务

先用多个 `sh` 实现构建，再合并成 Agent 侧脚本；比较日志、执行时间和 Pipeline Step 数量；把脚本失败映射为明确的 `error` 或 `unstable`。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/pipeline-best-practices/
- https://www.jenkins.io/doc/pipeline/steps/
