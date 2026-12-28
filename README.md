# 09 Environment 环境变量

## 变量来源

Jenkins 环境变量可能来自系统、Job、构建参数、Pipeline `environment`、Stage `environment`、`withEnv` 和 Credentials Binding。变量越靠近 Stage，作用范围越小，越容易控制。

## 三种常见写法

```groovy
environment {
    APP_NAME = 'payment-api'
}

stage('Test') {
    environment { TEST_ENV = 'ci' }
    steps { sh 'echo "$APP_NAME $TEST_ENV"' }
}

steps {
    withEnv(['LOG_LEVEL=INFO']) {
        sh 'echo "$LOG_LEVEL"'
    }
}
```

## Groovy 与 Shell 的边界

```groovy
// 推荐：Shell 展开环境变量，避免 Groovy 处理 Secret
sh 'curl -H "Authorization: Bearer $API_TOKEN" https://example.test'

// 对普通变量可以使用 Groovy 插值，但 Secret 不要这样做
sh "echo ${env.BUILD_NUMBER}"
```

## 变量的常见陷阱

- `environment` 中的值通常按字符串处理，不要假定是布尔类型。
- 在 Pipeline 启动时计算 `env.X`，可能拿不到后续 Stage 才生成的值。
- `PATH` 修改要确认 Jenkins 服务账号实际生效。
- Windows 使用 `%VAR%` 或 PowerShell `$env:VAR`，不要直接套用 Linux 写法。
- 环境变量不是 Secret 存储；注入 Secret 后仍要防止命令回显和文件落盘。

## 企业实践

环境地址、镜像仓库、超时时间可以用环境变量；密码、Token、证书、私钥只能通过 Credentials。生产和测试不要仅靠一个可修改的环境变量区分，发布权限还要由 Job、Folder、RBAC 和审批控制。

## 练习任务

分别使用 Pipeline 级、Stage 级和 `withEnv` 设置变量，观察变量在不同 Stage 的可见范围；再用 `printenv` 或 PowerShell 输出非敏感变量进行验证。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/#using-environment-variables
- https://www.jenkins.io/doc/pipeline/steps/workflow-basic-steps/#withenv-set-environment-variables
