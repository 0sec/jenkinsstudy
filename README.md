# 23 Script 与 Shared Library

## 为什么需要 Shared Library

当多个团队重复编写 Checkout、Maven 构建、Trivy 扫描、Harbor 登录、通知和发布审批时，直接复制 Jenkinsfile 会造成规则漂移。Shared Library 把跨项目流程抽成版本化、可评审、可复用的库。

## 推荐目录

```text
company-pipeline-library/
├── vars/
│   ├── standardCi.groovy
│   └── securityGate.groovy
├── src/org/company/pipeline/
│   └── ImageReference.groovy
└── resources/org/company/pipeline/
    └── default-config.yaml
```

- `vars/`：暴露给 Jenkinsfile 直接调用的全局步骤。
- `src/`：类和可测试的业务逻辑，包名要规范。
- `resources/`：通过 `libraryResource` 读取的模板和配置。

## 使用方式

```groovy
@Library('company-pipeline-library@v1.4.0') _

pipeline {
    agent any
    stages {
        stage('CI') {
            steps { standardCi(appName: 'payment-api') }
        }
    }
}
```

生产项目应固定 Library 版本或 Git Tag，不要默认跟随未验证的 `main`。升级 Shared Library 要有兼容性测试、变更日志和回滚版本。

## 受信任与不受信任库

能够调用 Jenkins 内部 API 或高权限操作的库属于高信任边界，必须由受控团队维护；普通项目库应尽量运行在 Groovy Sandbox 中。任何人都能修改的仓库不能被当作生产级 Trusted Library。

## Script 的边界

Jenkinsfile 中的 `script {}` 适合少量动态逻辑；复杂逻辑应放在 Shared Library 或仓库脚本中。不要在 Shared Library 中隐藏关键安全门禁，也不要通过反射、任意脚本或绕过 Script Approval 扩大权限。

## 测试和治理

- 对公共步骤做 Pipeline Unit 测试。
- 对不同参数、失败分支、凭据缺失和回滚逻辑做测试。
- 记录调用方、库版本和发布结果。
- 变更通过代码评审，禁止直接在 Controller 上修改生产脚本。

## 练习任务

1. 把三个项目重复的 `trivy fs` 逻辑抽成 `securityGate.groovy`。
2. 给共享步骤增加参数校验和统一错误消息。
3. 用 Tag 发布 `v1.0.0`，让项目固定版本调用。
4. 模拟库升级失败，回滚到上一版本。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/shared-libraries/
- https://www.jenkins.io/doc/book/managing/script-approval/
- https://www.jenkins.io/doc/book/pipeline/development/
