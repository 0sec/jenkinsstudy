# 34 企业案例：Nexus 测试制品、Release 制品和审批

## 业务目标

一个成熟的制品流程不能把所有构建都当成正式 Release。本案例使用同一份源码和同一次测试，根据发布通道把制品放入不同 Nexus 仓库：

```text
任意 feature/MR/开发分支
  → 编译和测试一次
  → java-app:0.0.1-<BUILD>-<SHA>-SNAPSHOT
  → Nexus maven-snapshots

main/devsecops/Tag
  → 编译和测试一次
  → 人工审批
  → java-app:0.0.1
  → Nexus maven-releases
```

## 测试制品和 Release 制品的区别

| 通道 | 示例版本 | 仓库 | 是否允许覆盖 | 适用场景 |
|---|---|---|---|---|
| `test` | `0.0.1-58-a1b2c3d4e5f6-SNAPSHOT` | `maven-snapshots` | 由 Snapshot 策略管理 | feature、MR、集成测试 |
| `release` | `0.0.1` | `maven-releases` | 通常不允许 | 已评审的正式版本 |

测试制品的版本包含 Jenkins 构建号和 Git 短 SHA，能够反查来源。Release 版本不包含构建号，必须由版本管理和审批流程保证唯一性。

## 前置条件

- 先完成 `35-nexus-maven-publish` 的 Nexus、CA 和 `nexus-maven` 凭据配置；
- Nexus 存在 `maven-snapshots` 和 `maven-releases` hosted repository；
- Jenkins Agent 有 JDK 17、Maven、curl；
- `linux` Agent 的 Java truststore 信任本地 HTTPS 根证书；
- Script Path：`jenkins/05-enterprise-cases/38-nexus-test-release-promotion/Jenkinsfile`。

## 运行方式

### 发布测试制品

参数选择：

```text
ARTIFACT_CHANNEL=test
```

它会从当前分支构建并发布 Snapshot，不需要生产审批。适合 feature 分支、MR 合并后的集成测试或测试环境依赖验证。

### 发布 Release 制品

要求：

- 当前是 `main`/`devsecops` 分支，或者是 Tag 构建；
- `RELEASE_VERSION` 使用非 Snapshot 版本，例如 `0.0.1`；
- 通过 `Release Approval` 人工审批；
- Nexus Release 仓库没有同一 GAV 的既有版本。

流水线会使用同一次构建产生的 JAR，复制为 Release 坐标后发布；不会在审批后重新编译一份不同内容的 JAR。

## 阶段讲解

### Select Artifact Channel

测试通道生成：

```text
0.0.1-${BUILD_NUMBER}-${GIT_SHA}-SNAPSHOT
```

Release 通道读取人工输入的 `RELEASE_VERSION`，并限制只能从主干或 Tag 进入。版本校验防止把 `-SNAPSHOT` 错误推入 `maven-releases`。

### Build and Test Once

无论测试还是 Release，都先执行一次 `mvn clean verify`。发布阶段只改变 Maven 坐标和文件名，使用同一个构建输出，避免“测试过 A，Release 发布 B”。更严格的企业流程会把测试制品从 Nexus 晋级到 Release 仓库，而不是在同一个 Job 中复制文件；本案例先帮助学习者理解两种仓库和审批边界。

### Prepare Maven Settings and POM

Jenkins 在 workspace 中生成临时 settings，并把项目 POM 的版本渲染为目标版本。原始 Git 文件不会被修改，构建结束后临时 settings 会删除。

### Release Approval

`input` 是流程门禁，不是权限边界的全部。生产环境仍需要 Jenkins Folder/Role 权限、Nexus 最小权限、变更审批和审计记录。`submitter 'release-manager'` 的用户组名称应替换成实际 Jenkins 用户或组。

## 常见故障

| 现象 | 原因 | 处理 |
|---|---|---|
| 测试制品发布成功但无法下载 | Snapshot 坐标或 metadata 查询错误 | 检查 GAV、仓库 URL 和 Nexus metadata |
| Release 被拒绝 | 同版本已存在或仓库权限不足 | 使用新版本、检查 Nexus privilege |
| Snapshot 推到 releases | 仓库选择和版本规则不一致 | 保持 `-SNAPSHOT` 与 `maven-snapshots` 配对 |
| feature 分支可以发 Release | 分支限制被绕过或 Job 权限过大 | 检查 `BRANCH_NAME`、Tag、Folder 权限 |
| 审批等待太久 | 审批人不在线或 `submitter` 配置错误 | 检查 Jenkins input 页面和用户组 |
| Release 审批后重新构建 | 把构建和审批拆成了两个不受控 Job | 传递同一 JAR checksum 或使用制品晋级 |

## 练习任务

1. 从 feature 分支发布一个测试制品，并在 Nexus UI 中按 GAV 搜索。
2. 用相同的 `RELEASE_VERSION` 再发布一次，观察 Nexus 的不可覆盖策略。
3. 把 Release 从 `devsecops` 分支改到 feature 分支，确认流水线阻断。
4. 在审批前修改源码，说明为什么不能重新 checkout 并重新构建，而应该固定待发布制品。
5. 增加 SHA-256 校验：记录测试制品和 Release 制品的 checksum，证明两者内容一致。

## 回滚与清理

正式 Release 不建议删除后重发同一版本。应用回滚应选择上一个已验证的 Release 版本；Snapshot 则由 Nexus cleanup policy 定期清理。若测试制品包含敏感数据或错误依赖，应按照 Nexus 管理流程删除组件并记录原因，不能让 Jenkins 任意调用删除 API。

## 思考题与参考答案

### 问题 1：为什么测试制品和 Release 制品要使用不同仓库？

参考答案：不同仓库可以使用不同权限、保留策略、覆盖规则和消费方。测试制品流动快，Release 制品需要稳定、不可覆盖和严格审批。

### 问题 2：为什么 Release 不能只靠 Jenkins 参数控制？

参考答案：Jenkins 参数只是流程输入，用户是否能启动 Job、批准 input、访问 Nexus 和读取生产环境还需要 Jenkins RBAC、Folder 权限、凭据权限和 Nexus privilege 共同约束。

### 问题 3：为什么“重新构建同一 Git commit”也不一定是同一个制品？

参考答案：依赖、基础镜像、插件、构建时间或外部仓库内容可能变化。更可靠的做法是保存并晋级已经测试的 JAR，并记录 checksum、Commit 和构建环境。
