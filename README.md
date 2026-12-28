# 03 Pipeline 完整结构

## Declarative Pipeline 的主要区域

```text
pipeline
├── agent        执行节点
├── options      超时、日志、并发等策略
├── parameters   构建参数
├── environment  环境变量
├── triggers     定时或外部触发
├── tools        Jenkins 工具安装器
├── stages       业务阶段
│   └── stage
│       ├── agent
│       ├── when
│       ├── options
│       ├── input
│       └── steps
└── post         成功、失败、清理和通知
```

## 执行顺序

通常先处理 Pipeline 级选项和参数，再分配 Agent；进入每个 Stage 后，Jenkins 根据 Stage 级选项、`when` 条件和 `input` 决定是否执行 `steps`，最后运行对应的 `post`。

## 推荐结构

```groovy
pipeline {
    agent { label 'linux' }
    options { timestamps(); timeout(time: 30, unit: 'MINUTES') }
    parameters { booleanParam(name: 'RUN_SCAN', defaultValue: true) }
    environment { APP_NAME = 'demo' }
    stages {
        stage('Checkout') { steps { checkout scm } }
        stage('Build') { steps { sh './ci/build.sh' } }
        stage('Test') { steps { sh './ci/test.sh' } }
    }
    post { always { cleanWs() } }
}
```

## 设计原则

- Stage 名称要表达业务动作，不要使用 `stage1`、`stage2`。
- 每个 Stage 只负责一个可观察的目标。
- 在 Pipeline 级别设置总超时，在关键 Stage 设置更短的阶段超时。
- 生产发布前设置审批和安全门禁，不要把所有逻辑写在一个 Stage 中。
- `post` 中优先做报告归档、通知和清理，不要依赖工作区仍然完整。

## 常见错误

- `stages` 写成 `stage` 或把 `steps` 放到错误层级。
- 在 Declarative 顶层直接写普通 Groovy 语句，应该放进 `script`。
- 使用全局 Agent 导致所有阶段都占用 Docker 或高权限节点。
- 没有总超时，网络异常时执行器长期被占用。

## 练习任务

给本目录 Jenkinsfile 增加 `parameters`、`environment`、`post`，然后分别构造成功、失败和超时场景，观察日志与构建状态。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/
- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
