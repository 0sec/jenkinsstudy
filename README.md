# 11 Pipeline Options

## 作用

`options` 用于给整个 Pipeline 或单个 Stage 设置运行策略，不直接执行编译或部署。它是企业流水线稳定性和资源治理的核心区域。

## 常用 Pipeline 级 Options

```groovy
options {
    timestamps()
    timeout(time: 60, unit: 'MINUTES')
    disableConcurrentBuilds(abortPrevious: true)
    skipDefaultCheckout(true)
    buildDiscarder(logRotator(numToKeepStr: '30', artifactNumToKeepStr: '10'))
    preserveStashes(buildCount: 5)
    skipStagesAfterUnstable()
}
```

| Option | 作用 | 企业注意事项 |
|---|---|---|
| `timestamps` | 为日志增加时间 | 便于故障定位和审计 |
| `timeout` | 超时自动中止 | 保护执行器和外部连接 |
| `disableConcurrentBuilds` | 禁止同 Job 并发 | 发布 Job 通常必须启用 |
| `skipDefaultCheckout` | 手工控制 checkout | 多仓库或清理工作区时使用 |
| `buildDiscarder` | 清理旧构建 | 与制品长期保存策略分开 |
| `preserveStashes` | 保留 stash | 配合 Restart from Stage |
| `skipStagesAfterUnstable` | 不稳定后跳过后续阶段 | 防止质量不合格仍然发布 |

## Stage 级 Options

Stage 内可以使用 `timeout`、`retry`、`skipDefaultCheckout` 等选项，对某一个阶段设置更精细的策略。网络探测可以重试，生产发布通常不应盲目重试。

## 设计原则

- 总超时保护整个流水线，阶段超时保护关键调用。
- `retry` 只用于瞬时故障，不要把代码缺陷重试成“偶尔通过”。
- 构建保留数量和制品保留数量要依据审计、磁盘和合规要求设置。
- 不能用 `disableConcurrentBuilds` 替代环境锁或发布顺序控制。

## 练习任务

给本目录 Jenkinsfile 依次增加 `timestamps`、`timeout`、`buildDiscarder` 和 `disableConcurrentBuilds`，构造两个并发构建观察第二个构建的行为。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#options
- https://www.jenkins.io/doc/book/pipeline/running-pipelines/
