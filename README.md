# 14 构建、测试与制品归档

## 标准 CI 流程

```text
Checkout -> 依赖恢复 -> 编译/构建 -> 单元测试 -> 代码质量 -> 安全扫描
         -> 生成制品 -> 测试报告/制品归档 -> 提供发布输入
```

## 构建要点

- 固定 JDK、Maven/Gradle、Node 或 Go 版本，避免 Agent 环境漂移。
- 依赖下载使用可信镜像或内部代理，并记录依赖锁定文件。
- 构建命令放在仓库脚本中，Jenkinsfile 负责调用和编排。
- 产物名称包含应用版本、Commit SHA 或 Build Number，禁止使用无意义的 `app-latest.jar`。

## 测试结果与制品不是一回事

```groovy
junit testResults: '**/target/surefire-reports/*.xml', allowEmptyResults: false
archiveArtifacts artifacts: '**/target/*.jar', fingerprint: true
```

`junit` 解析测试结果并在 Jenkins 中展示趋势；`archiveArtifacts` 保存构建文件供下载或下游 Job 使用。长期保存的镜像、Jar、SBOM 应进入 Harbor、Nexus、Artifactory 或对象存储，不能只依赖 Jenkins 本地磁盘。

## 可追溯性

每个制品至少关联：仓库、分支、Commit SHA、构建号、构建时间、构建工具版本、扫描结果和审批记录。镜像发布时进一步记录镜像 digest。

## 失败处理

测试失败通常阻断发布；非阻断质量检查应显式标记 `UNSTABLE`，不能让构建显示 SUCCESS 却把风险隐藏在日志中。

## 练习任务

用 Maven 或示例项目完成编译、JUnit 报告、Jar 归档和 SHA 元数据生成，并在失败测试后确认报告仍可查看。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- https://www.jenkins.io/doc/pipeline/steps/junit/
- https://www.jenkins.io/doc/pipeline/steps/workflow-basic-steps/#archiveartifacts-archive-the-artifacts
