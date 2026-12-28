# 24 企业案例：GitLab + Maven CI

## 业务目标

开发人员向 GitLab 提交 Java 代码后，Jenkins 自动检出指定 Commit，使用固定 JDK/Maven 构建，执行单元测试，归档 JAR 和 JUnit 报告，并为后续镜像构建提供可追溯输入。

## 流水线流程

```text
GitLab Webhook
  -> Jenkins Multibranch/SCM checkout
  -> JDK/Maven 版本检查
  -> mvn clean package
  -> mvn test
  -> JUnit 报告
  -> JAR 制品和 build-info 归档
```

## 关键实现

- `checkout scm` 使用 Job 已配置的仓库和分支。
- `mvn -B` 使用批处理模式，避免交互式等待。
- `-DskipTests` 只能用于先打包，必须在后续 Stage 真正执行测试。
- `junit` 解析 Surefire XML，失败时也要保留报告。
- JAR、Commit SHA、构建号和 JDK/Maven 版本一起写入构建元数据。

## 企业优化

- 使用 Maven 私服/代理，禁止构建时随意访问不可信公共源。
- Maven 本地仓库缓存应位于 Agent 的受控缓存目录，不要在不同信任项目之间共享未清理的工作区。
- 通过 `pom.xml` 锁定插件和依赖版本。
- 把 SAST、SCA、Secret Scan 放在 Maven 构建后、镜像构建前。
- 构建失败、测试失败和质量不稳定要分别统计，不能都显示为成功。

## 运行前配置

- Jenkins Agent 标签：`linux`。
- 工具：JDK、Maven、Git。
- GitLab 凭据：`gitlab-https`，实际使用时按仓库权限替换。
- 测试报告路径：`**/target/surefire-reports/*.xml`。

## 常见问题

- Jenkins 服务账号找不到 `java`：检查工具配置和 PATH。
- 没有生成 JUnit XML：确认测试框架和 Surefire 配置。
- 依赖下载超时：检查 Maven 代理、DNS、证书和网络策略。
- 构建能通过但制品不可追溯：补充 Commit SHA 和构建元数据。

## 练习任务

故意引入一个测试失败，确认构建失败但 JUnit 报告仍可查看；再恢复代码，确认 JAR 和 `build-info.txt` 均归档。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- https://www.jenkins.io/doc/pipeline/steps/junit/
- https://www.jenkins.io/doc/book/pipeline/pipeline-best-practices/
