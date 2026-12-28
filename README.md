# 32 企业案例：多分支和 MR 构建门禁

## 业务目标

一个仓库只维护一份 Jenkinsfile，由 Multibranch Pipeline 自动为 feature、MR、主干和 Tag 创建子任务。不同来源执行不同门禁：

```text
feature branch / MR
  → checkout
  → 编译、单元测试
  → JUnit 报告
  → 不访问发布凭据、不部署生产

main / devsecops
  → 完整 CI
  → 可进入制品发布

release tag
  → 完整 CI
  → 可进入 Release 制品审批
```

## Jenkins 配置

创建 **Multibranch Pipeline**，配置 GitLab Branch Source：

- 仓库 URL 和读取凭据；
- Branch Discovery 和 Merge Request Discovery；
- Script Path：`jenkins/05-enterprise-cases/36-multibranch-maven-build/Jenkinsfile`；
- GitLab Webhook 指向 Jenkins 的分支/MR 触发端点；
- 定期分支索引作为 Webhook 丢失时的兜底。

Agent 需要 JDK 17、Maven 和 Git。本案例不需要 Nexus、Harbor 或 Kubernetes 凭据。

## Jenkinsfile 关键点

### `BRANCH_NAME`、`CHANGE_ID` 和 `TAG_NAME`

Multibranch Pipeline 会注入这些环境变量：

| 变量 | 典型值 | 用途 |
|---|---|---|
| `BRANCH_NAME` | `feature/login`、`main` | 分支判断 |
| `CHANGE_ID` | `123` | MR/PR 判断 |
| `CHANGE_TARGET` | `main` | MR 目标分支 |
| `TAG_NAME` | `v1.2.0` | Tag 构建判断 |

`when { changeRequest() }` 比手工解析 `CHANGE_ID` 更清晰；`when { buildingTag() }` 专门匹配 Tag 构建。

### 为什么 MR 不应该拿生产凭据

MR 的 Jenkinsfile 可能来自不可信分支。即使 GitLab 代码评审可信，也不应让任意 MR 直接读取 Nexus 发布密码、Docker Socket 或生产 kubeconfig。因此本案例的 MR 阶段只执行源码 checkout、编译和测试。

## 练习任务

1. 创建 `feature/demo` 分支，观察 Multibranch 是否自动创建子任务。
2. 创建一个 MR，确认 `PR Gate` 执行而 `Mainline Handoff` 不执行。
3. 合并到 `devsecops`，确认主干阶段执行。
4. 创建 `v0.0.1-test` Tag，确认 `Tag Handoff` 执行。
5. 在 feature 分支恶意增加一个读取凭据的步骤，讨论 Jenkins Folder、Trusted Library 和受保护凭据如何阻止越权。

## 常见问题

| 现象 | 排查方向 |
|---|---|
| 分支没有自动出现 | Branch indexing、Webhook、GitLab API 权限 |
| MR 没有触发 | Merge Request Discovery、Webhook 事件类型、源/目标项目配置 |
| 所有分支都执行发布 | 检查是否把发布步骤放在 `when` 之外 |
| Tag 构建没有生成 | Tag Discovery、Tag webhook 和 Script Path |
| MR 能读取生产凭据 | 立即停用凭据并检查 Folder/Job 权限；不要依赖 Jenkinsfile 自我约束 |

## 思考题与参考答案

### 问题 1：为什么不为每个分支复制一个 Jenkins Job？

参考答案：Multibranch Pipeline 根据仓库分支自动创建和清理子任务，减少配置漂移，并让 Jenkinsfile 与源码版本一起评审。

### 问题 2：为什么 Release 制品更适合由 Tag 触发？

参考答案：Tag 是明确的版本意图和审计点，比任意分支构建更适合触发不可覆盖的 Release 制品发布。

### 问题 3：MR 构建通过是否代表可以部署生产？

参考答案：不代表。MR 只证明当前变更通过了规定的 CI 门禁，生产还需要合并、版本、审批、制品完整性和环境健康检查。

## 关联案例

- `../28-gitlab-maven-ci/`：Maven 基础 CI
- `../35-nexus-maven-publish/`：发布 Snapshot 制品
- `../38-nexus-test-release-promotion/`：测试和 Release 制品流程
