# 24 Jenkins 常用变量教学场景

## 学习目标

Jenkinsfile 中的变量来自多个上下文，混用时很容易出现“值为空、作用域不对、Secret 泄露或分支判断失效”。本实验集中观察：

- Jenkins 内置环境变量；
- `params` 构建参数和参数对应的环境变量；
- Git、Multibranch、MR/PR、Tag 变量；
- `currentBuild` 构建对象属性；
- `WORKSPACE`、`pwd()`、临时目录和 Shell/PowerShell 变量；
- `withCredentials` 作用域变量；
- `environment`、`withEnv` 和 `env.X` 的区别。

Script Path：

```text
jenkins/03-pipeline-core/19-variables/Jenkinsfile
```

## 运行说明

普通 Pipeline 可以运行前 5 个阶段。要练习凭据作用域，先在 Jenkins 创建 `example-api-token`（Secret Text），再把 `SHOW_CREDENTIAL_SCOPE` 设置为 `true`。

本实验只打印非敏感值和 Secret 是否存在，绝不打印 Token 内容。

## 变量来源总览

| 来源 | 访问方式 | 类型/特点 | 典型用途 |
|---|---|---|---|
| Jenkins 环境 | `env.BUILD_NUMBER`、`$BUILD_NUMBER` | 全部按字符串使用 | 构建号、工作区、Job 信息 |
| 构建参数 | `params.IMAGE_TAG` | 保留参数类型，推荐优先使用 | 用户输入、开关、环境选择 |
| 参数环境变量 | `$IMAGE_TAG`、`env.IMAGE_TAG` | 通常会注入为字符串 | 给 Shell/工具读取；复杂逻辑仍用 `params` |
| 构建对象 | `currentBuild.currentResult` | Groovy 对象属性 | 状态、描述、上一次构建 |
| 凭据绑定 | `$API_TOKEN` | 仅在 `withCredentials` 闭包内有效 | 登录外部系统，不可输出 |
| 自定义环境 | `environment {}`、`env.X=` | Pipeline 级或运行期 | 固定配置、阶段间传值 |
| 临时环境 | `withEnv(['KEY=value'])` | 闭包内有效 | 单个步骤的临时覆盖 |
| Shell 进程 | `"$KEY"` | 由 Jenkins 传入进程 | 调用 Maven、Docker、kubectl |
| Windows PowerShell | `$env:KEY` | PowerShell 语法 | Windows Agent 步骤 |

## 一、Jenkins 内置环境变量

### 构建和 Job 标识

| 变量 | 解释 | 常见用途 |
|---|---|---|
| `BUILD_NUMBER` | 当前 Job 的递增构建号 | 镜像 tag、测试制品版本、构建目录 |
| `BUILD_ID` | 当前构建标识；新版本中通常与构建号相关 | 兼容旧脚本时使用，优先使用 `BUILD_NUMBER` |
| `BUILD_TAG` | Jenkins 生成的唯一构建标签，常见形式包含 Job 和构建号 | Docker 容器名、临时资源名 |
| `BUILD_URL` | 当前构建的 URL | 通知和审计链接 |
| `RUN_DISPLAY_URL` | 由相关插件提供的更适合展示的构建 URL | ChatOps/邮件中的链接 |
| `JOB_NAME` | Job 全名，Multibranch 中包含文件夹和分支路径 | 审计、归档路径、通知标题 |
| `JOB_BASE_NAME` | Job 最后一级名称 | 简短应用名；不要用它代替 `JOB_NAME` 做全局唯一标识 |
| `JOB_URL` | Job 页面 URL | Job 级通知 |
| `EXECUTOR_NUMBER` | 当前节点上的执行器编号 | 排障；不要用于生成全局唯一版本 |

### Agent 和工作区

| 变量/方法 | 解释 | 注意事项 |
|---|---|---|
| `NODE_NAME` | 当前 Agent 节点名；Controller 执行时可能是 `built-in` | 记录执行位置，不能作为稳定资源名 |
| `NODE_LABELS` | 当前节点标签集合 | 诊断 Agent 选择，不要把业务逻辑硬编码为标签字符串 |
| `WORKSPACE` | Jenkins 分配的工作区绝对路径 | 只在当前节点有效，不要把它写入制品或跨节点假设路径相同 |
| `WORKSPACE_TMP` | 工作区临时目录，部分 Jenkins/插件版本才提供 | 可使用 `pwd(tmp: true)` 获得更可靠的临时目录 |
| `pwd()` | 返回当前工作目录 | `dir('subdir')` 后会随上下文变化 |
| `pwd(tmp: true)` | 返回工作区专用临时目录 | 放置短期 settings、报告或中间文件 |
| `JENKINS_URL` | Jenkins 根 URL，配置了 Jenkins URL 时才可靠 | 通知链接；不要在没有配置时自行拼接 |
| `JENKINS_HOME` | Jenkins 主目录，通常只适合 Controller/平台运维上下文 | 普通 Agent 不应依赖它，也不要让 Pipeline 写入 |

## 二、SCM 和 Multibranch 变量

Git 变量通常由 Git 插件提供；`BRANCH_NAME`、`CHANGE_*`、`TAG_*` 主要由 Multibranch/Branch API 提供，不是所有 Job 都有。

| 变量 | 解释 | 适用场景 |
|---|---|---|
| `GIT_COMMIT` | 当前 checkout 的完整 Commit SHA | 镜像标签、制品元数据、审计 |
| `GIT_BRANCH` | Git 插件识别的分支引用 | 普通 SCM Job；Multibranch 优先看 `BRANCH_NAME` |
| `GIT_URL` | Git 仓库 URL | 审计和构建元数据 |
| `GIT_PREVIOUS_COMMIT` | 上一次构建的 Commit | 增量变更分析 |
| `GIT_PREVIOUS_SUCCESSFUL_COMMIT` | 上一次成功构建的 Commit | 计算“自上次成功后的变更” |
| `BRANCH_NAME` | Multibranch 当前分支名 | `when { branch 'main' }`、分支策略 |
| `CHANGE_ID` | MR/PR 编号；普通分支为空 | 识别变更请求 |
| `CHANGE_TARGET` | MR/PR 目标分支 | 只允许合入主干的门禁 |
| `CHANGE_BRANCH` | MR/PR 源分支 | 记录来源 |
| `CHANGE_FORK` | Fork 来源信息，视 SCM 插件而定 | 不可信代码边界判断 |
| `CHANGE_URL` | MR/PR 页面 URL | 审计和通知 |
| `CHANGE_TITLE` | MR/PR 标题 | 通知和人工审批上下文 |
| `CHANGE_AUTHOR` | MR/PR 作者 ID | 审计；不要单独作为授权依据 |
| `CHANGE_AUTHOR_DISPLAY_NAME` | 作者显示名 | 通知展示 |
| `CHANGE_AUTHOR_EMAIL` | 作者邮箱，可能为空或受隐私配置影响 | 通知；不要假设一定存在 |
| `TAG_NAME` | Tag 构建的 Tag 名 | Release 版本和发布门禁 |
| `TAG_TIMESTAMP` | Tag 时间戳，插件提供时可用 | 构建元数据 |
| `TAG_UNIXTIME` | Tag Unix 时间，插件提供时可用 | 机器排序 |
| `TAG_DATE` | Tag 日期，插件提供时可用 | 展示；不要用它替代版本号 |

推荐判断方式：

```groovy
when {
    changeRequest()       // MR/PR
}

when {
    allOf {
        branch 'main'
        not { changeRequest() }
    }
}

when {
    buildingTag()         // Tag 构建
}
```

不要只用 `GIT_BRANCH == 'origin/main'` 判断生产分支，因为不同 SCM Job、Multibranch 和插件版本的值格式可能不同。

## 三、参数变量：`params` 优先

定义：

```groovy
parameters {
    string(name: 'IMAGE_TAG', defaultValue: '', description: '镜像版本')
    choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '目标环境')
    booleanParam(name: 'RUN_SCAN', defaultValue: true, description: '是否扫描')
}
```

读取：

```groovy
def imageTag = params.IMAGE_TAG?.trim()
def deployEnv = params.DEPLOY_ENV
def runScan = params.RUN_SCAN
```

| 写法 | 说明 |
|---|---|
| `params.IMAGE_TAG` | 推荐；保留参数语义，便于 Groovy 判断 |
| `env.IMAGE_TAG` | 参数通常也会进入环境变量，传给 Shell 方便，但可能都是字符串 |
| `$IMAGE_TAG` | Shell 中读取环境变量 |
| `$env:IMAGE_TAG` | Windows PowerShell 中读取环境变量 |

参数是用户输入，不是信任边界。分支、版本、镜像和 kubectl 资源名必须做格式校验，不能直接拼进 Shell、SQL 或 URL。

## 四、`currentBuild` 常用属性

| 属性 | 解释 |
|---|---|
| `currentBuild.currentResult` | 当前结果，通常为 `SUCCESS`、`UNSTABLE`、`FAILURE`、`ABORTED` 等 |
| `currentBuild.result` | 可读/可写的构建结果；运行中可能为 `null`，不要过早当成成功 |
| `currentBuild.number` | 当前构建号，与 `BUILD_NUMBER` 对应 |
| `currentBuild.displayName` | Jenkins 页面显示名称，可设置为 `#58 test a1b2c3d` |
| `currentBuild.description` | 构建描述，可放环境、版本、Commit 摘要，不要放 Secret |
| `currentBuild.startTimeInMillis` | 开始时间的毫秒时间戳 |
| `currentBuild.duration` | 已完成构建的耗时毫秒数 |
| `currentBuild.durationString` | 人类可读耗时字符串 |
| `currentBuild.absoluteUrl` | 当前构建的绝对 URL，配置完整 URL 时才可靠 |
| `currentBuild.previousBuild` | 上一次构建对象，可能为空 |
| `currentBuild.previousSuccessfulBuild` | 上一次成功构建，可能为空 |

注意：`currentBuild` 是 Pipeline 对象，不要把所有内部属性递归打印；有些属性依赖插件或 Jenkins 版本。

## 五、凭据变量的作用域

```groovy
withCredentials([
    usernamePassword(
        credentialsId: 'harbor-robot',
        usernameVariable: 'REGISTRY_USER',
        passwordVariable: 'REGISTRY_PASSWORD'
    )
]) {
    sh '''
        set +x
        printf '%s' "$REGISTRY_PASSWORD" | docker login harbor.example \
            --username "$REGISTRY_USER" --password-stdin
    '''
}
```

`REGISTRY_USER` 和 `REGISTRY_PASSWORD` 不是 Jenkins 固定变量，而是本次绑定人为指定的变量名。它们只应在闭包内使用。不要：

- 使用 Groovy 双引号把 Secret 插入命令；
- `echo $REGISTRY_PASSWORD`；
- 把 settings.xml、Token 文件或环境快照归档；
- 让不可信 MR 访问生产凭据。

## 六、环境变量的作用域和优先级

### `environment {}`

适合声明稳定配置：

```groovy
environment {
    APP_NAME = 'java-app'
    REGISTRY = 'harbor.devsecops.test'
}
```

### `withEnv`

适合临时覆盖：

```groovy
withEnv(['MAVEN_OPTS=-Dmaven.repo.local=.m2']) {
    sh 'mvn -B test'
}
```

### `env.X = ...`

适合在 `script` 中生成后供后续 Stage 使用：

```groovy
script {
    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${env.GIT_COMMIT.take(12)}"
}
```

跨 Stage 传值应使用经过校验的短字符串。大 JSON、日志、SBOM 和二进制应使用文件、`stash/unstash`、制品库或对象存储，不要塞进环境变量。

## 七、企业中最常用的变量组合

### 镜像 tag

```groovy
def sha = (env.GIT_COMMIT ?: 'nogit').take(12)
env.IMAGE_TAG = "${env.BUILD_NUMBER}-${sha}"
```

### 构建审计标签

```groovy
currentBuild.displayName = "#${env.BUILD_NUMBER} ${env.BRANCH_NAME ?: 'manual'}"
currentBuild.description = "commit=${env.GIT_COMMIT ?: 'n/a'}; env=${params.DEPLOY_ENV}"
```

### 分支和 MR 门禁

```groovy
if (env.CHANGE_ID) {
    // MR 只做验证，不使用生产凭据
} else if (env.BRANCH_NAME == 'main') {
    // 主干可以进入发布前阶段
}
```

## 思考题与参考答案

### 问题 1：为什么同一个值既能写成 `params.X` 又能写成 `$X`？

参考答案：`params.X` 是 Jenkins Pipeline 参数对象，`$X` 是传给 Shell 的环境变量。两者经常关联，但类型和作用域不同；复杂逻辑使用 `params`，外部命令使用环境变量。

### 问题 2：为什么 `WORKSPACE` 不能写进最终制品？

参考答案：工作区路径包含节点和 Job 上下文，换节点或换 Job 后会变化，不是可复现的构建输入；制品应记录 Git commit、构建号和工具版本。

### 问题 3：为什么不能把所有 `env` 变量完整打印到日志？

参考答案：环境中可能包含凭据绑定、服务 Token 或插件注入的敏感信息。只打印白名单变量，Secret 只检查是否存在，不打印值。

### 问题 4：为什么 `BRANCH_NAME` 为空不一定是错误？

参考答案：普通 Pipeline、手工 Job 或非 Multibranch Job 可能没有 Branch API 上下文。需要先区分 Job 类型，再选择 `BRANCH_NAME`、Git 插件变量或参数。

## 清理

本实验不会创建外部资源。若启用了 `example-api-token`，测试结束后删除或禁用该教学凭据。
