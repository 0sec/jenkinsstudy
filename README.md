# 32 流水线可靠性、并发与重启

## 为什么需要这些控制

CI/CD 的失败不只来自代码，也来自网络抖动、镜像仓库超时、Agent 重启、审批无人处理和多个构建相互覆盖。可靠流水线要明确哪些失败可重试、哪些失败应立即阻断，以及如何恢复到某个已完成阶段。

## 关键机制

| 机制 | 解决问题 | 使用边界 |
|---|---|---|
| `timeout` | 无限等待 | Pipeline 和关键 Stage 都应设置 |
| `retry` | 瞬时网络/Agent 故障 | 不要重试代码缺陷和生产副作用 |
| `catchError` | 记录失败但继续收集证据 | 明确最终为 FAILURE/UNSTABLE |
| `warnError` | 将检查结果标为不稳定 | 不适合严重安全风险 |
| `disableConcurrentBuilds` | 同 Job 相互覆盖 | 发布 Job 通常启用 |
| `milestone` | 旧构建淘汰 | 适合连续提交的发布队列 |
| `preserveStashes` | 支持阶段重启 | 只适合中间小文件 |

## 重试边界

可以重试：获取依赖、读取 Registry、等待短暂的 Agent 连接。不要重试：数据库迁移、扣款、生产变更、不可幂等的 API 调用，除非业务接口有幂等键。

## 并发发布

`disableConcurrentBuilds` 解决同一个 Job 的并发；跨 Job 或跨环境还可能需要 Lockable Resources、队列策略、发布窗口和数据库迁移锁。`milestone` 可以让旧构建在新构建通过发布节点后停止，避免旧版本覆盖新版本。

## Restart from Stage

Declarative Pipeline 可以从已完成的顶层 Stage 重启。若重启阶段依赖之前的 `stash`，需要 `preserveStashes(buildCount: N)`；大制品不要依赖 stash，应使用 Harbor/Nexus/对象存储。

## 练习任务

构造一次网络命令失败并使用 `retry`，构造一次测试失败并用 `catchError` 收集报告，再启动两个发布构建观察并发和 milestone 行为。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/running-pipelines/
- https://www.jenkins.io/doc/book/pipeline/syntax/
- https://www.jenkins.io/doc/pipeline/steps/pipeline-milestone-step/
