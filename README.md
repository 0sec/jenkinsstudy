# 01 Jenkinsfile 是什么

## 学习目标

理解 Jenkinsfile、Pipeline、Job、Build、Stage、Step、Controller 和 Agent 的关系，并能够创建第一个可运行的 Declarative Pipeline。

## 官方定义

Jenkinsfile 是提交到源码仓库中的文本文件，用来描述软件从 Checkout、Build、Test、Scan、Package 到 Deploy 的自动化流程。官方推荐将 Jenkinsfile 放入源码管理，而不是只保存在 Jenkins UI 中，这样可以获得代码评审、版本追踪和审计记录。

## 最小结构

```groovy
pipeline {
    agent any
    stages {
        stage('Hello') {
            steps {
                echo 'Hello Jenkins'
            }
        }
    }
}
```

执行顺序是：Jenkins 解析 `pipeline` → 分配 `agent` → 依次进入 `stages` → 执行 `steps`。Declarative Pipeline 中 `pipeline`、`agent`、`stages`、`stage` 和 `steps` 是最基本的结构。

## Jenkinsfile 如何被使用

1. 将 Jenkinsfile 提交到 GitLab/GitHub 等 SCM。
2. Jenkins 新建 Pipeline 或 Multibranch Pipeline。
3. 选择 `Pipeline script from SCM`。
4. 配置仓库地址、凭据和分支。
5. 配置 Script Path，例如 `jenkins/02-fundamentals/01-what-is-jenkinsfile/Jenkinsfile`。
6. Jenkins checkout 后解析并执行文件。

## 常见误区

- Jenkinsfile 不是 Shell 脚本，最外层必须是 Pipeline DSL。
- Jenkinsfile 中的 `sh`、`bat` 是 Jenkins Step，不是 Groovy 原生语法。
- `agent` 不只是运行环境，也决定工作区和执行器分配。
- 不要把密码、Token、kubeconfig 写进 Jenkinsfile。
- 生产发布不能只依赖 `echo`，必须有审批、门禁、健康检查和回滚。

## 练习任务

1. 修改 `Jenkinsfile` 中的 `echo` 内容并提交 Git。
2. 观察 Jenkins 的 Stage View 和 Console Output。
3. 故意删除 `agent any`，使用 Declarative Linter 查看错误。
4. 新增 `post { always { echo 'done' } }`，观察失败时是否仍执行。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- https://www.jenkins.io/doc/book/pipeline/getting-started/
