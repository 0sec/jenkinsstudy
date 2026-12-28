# 15 Stash 与 Unstash

## 作用

`stash` 用于在同一次 Pipeline 的不同 Agent 或 Stage 之间临时传递文件，`unstash` 用于恢复文件。典型场景是 Linux Agent 编译，Windows Agent 测试，或构建与部署使用不同节点。

## 示例

```groovy
stage('Build') {
    steps {
        sh './ci/build.sh'
        stash name: 'app-package', includes: 'target/*.jar', useDefaultExcludes: false
    }
}

stage('Deploy') {
    agent { label 'kubernetes-cli' }
    steps {
        deleteDir()
        unstash 'app-package'
        sh 'ls -l target/'
    }
}
```

## 生命周期和限制

Stash 默认只在当前构建期间可用，构建结束后通常会清理。它适合小型中间文件，不适合大镜像、大型压缩包、长期制品或跨流水线共享。大文件应上传制品库或对象存储。

## 与 archiveArtifacts 的区别

| 能力 | stash/unstash | archiveArtifacts |
|---|---|---|
| 目标 | 当前流水线阶段间传递 | 构建结果归档和下载 |
| 生命周期 | 临时 | 受构建保留策略控制 |
| 适合文件 | 小型中间产物 | 可追溯构建制品 |
| 跨 Job | 不适合 | 可通过复制/制品库实现 |

## Restart from Stage

Declarative Pipeline 可以从已完成的顶层 Stage 重启。如果重启的 Stage 依赖之前的 stash，需要在 `options` 中使用 `preserveStashes(buildCount: 5)`，否则重启时找不到原文件。

## 常见错误

- `stash` 的 `includes` 路径写错导致后续 Stage 无文件。
- 把几百 MB 的制品放进 stash 造成 Controller 磁盘和性能压力。
- 以为 stash 可以在另一条 Pipeline 中直接读取。
- 清理工作区后没有重新 `unstash`。

## 练习任务

在两个不同标签的 Agent 之间传递 Jar 和测试报告，观察 stash 大小、构建结束后的生命周期，并测试 `preserveStashes`。

## 官方资料

- https://www.jenkins.io/doc/pipeline/steps/workflow-basic-steps/#stash-stash-some-files-to-be-used-later-in-the-build
- https://www.jenkins.io/doc/book/pipeline/running-pipelines/
