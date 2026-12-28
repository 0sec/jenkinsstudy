# 13 post 构建后处理

## 作用

`post` 用于在 Stage 或 Pipeline 结束后处理报告、通知、清理和状态变化。它适合放置即使主步骤失败也需要执行的动作。

## 常见条件

```groovy
post {
    always { echo '无论结果如何执行' }
    success { echo '构建成功' }
    failure { echo '构建失败' }
    unstable { echo '构建不稳定' }
    changed { echo '与上一次构建状态不同' }
    aborted { echo '构建被中止' }
    cleanup { cleanWs() }
}
```

## Stage 级与 Pipeline 级

Stage 级 `post` 适合归档该阶段产生的测试报告；Pipeline 级 `post` 适合统一通知、清理和全局证据归档。两者可以同时存在，执行范围不同。

## 报告归档示例

```groovy
stage('Test') {
    steps { sh './ci/test.sh' }
    post {
        always {
            junit testResults: '**/target/surefire-reports/*.xml', allowEmptyResults: true
            archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
        }
    }
}
```

## 设计注意事项

- `always` 中的清理和归档也可能失败，必要时使用 `allowEmptyArchive` 或 `catchError`。
- 失败通知中不要直接拼接 Secret、完整环境变量或 kubeconfig。
- `cleanup` 适合删除临时文件，但不要在证据归档之前清空工作区。
- 失败后的 `post` 仍需要在 Agent 上运行，Agent 不可用时要考虑外部日志和制品保留。

## 练习任务

分别构造成功、失败、不稳定和中止四种状态，观察每个 `post` 条件是否触发，并确认 JUnit 报告在失败时仍能归档。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#post
- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
