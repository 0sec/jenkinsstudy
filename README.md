# 35 企业黄金流水线模板：把 CI/CD 最佳实践串起来

## 定位

这个案例不是替代前面的专题案例，而是把企业常见控制点组合成一条可审查的模板：

```text
受控 checkout
  → 分支/环境上下文校验
  → Maven 构建与测试 + 安全扫描并行
  → JAR 和 build evidence 归档
  → 生产审批
  → GitOps/受控部署交接
  → JUnit、状态、URL 和失败证据
```

Script Path：

```text
jenkins/05-enterprise-cases/39-enterprise-golden-pipeline/Jenkinsfile
```

## 这个模板刻意不做什么

- 不在 Jenkinsfile 中写生产密码；
- 不允许任意 feature 分支进入生产；
- 不直接执行生产 `kubectl apply`；
- 不把回滚成功伪装成候选版本发布成功；
- 不把完整环境变量、日志或 Secret 作为制品归档；
- 不把构建、测试、扫描、审批和部署结果混成一个无证据的 `echo`。

实际部署可以接入：

- `../30-kubernetes-direct-deploy`：测试环境直接部署；
- `../37-kubernetes-failed-deploy-rollback`：失败回滚；
- `../32-gitops-argocd`：生产 GitOps；
- `../34-multi-environment-release`：多环境审批。

## 关键最佳实践

### 1. 全局资源保护

`timeout`、`disableConcurrentBuilds`、`buildDiscarder` 和 `timestamps` 解决的是流水线资源、并发污染、历史膨胀和排障可读性问题。生产 Job 不应无限等待或无限保留日志。

### 2. 并行但不绕过门禁

Maven 测试和 Trivy 扫描可以并行缩短反馈时间，但两者都必须完成，后续制品归档和生产审批才能继续。并行适合相互独立的检查，不适合有顺序副作用的数据库、发布和回滚步骤。

### 3. 构建证据

`build-evidence.txt` 记录 Job、构建号、分支、Commit 和目标环境；实际企业应继续加入 JDK/Maven 版本、依赖锁定摘要、SBOM、扫描结果 URL、审批人和制品 digest。

### 4. 发布权限分离

本模板只做交接。生产部署由 GitOps 或受控发布 Job 完成，避免所有构建 Job 都拥有生产 kubeconfig。审批是流程控制，Jenkins RBAC、Folder 权限、凭据权限和 Argo CD Project 才是安全边界。

## 运行前配置

- Agent 标签 `linux`；
- JDK 17、Maven；
- 如果 `RUN_SECURITY_SCAN=true`，Agent 需要 `/opt/trivy/trivy`；
- 生产测试时把 `BRANCH_NAME`/`TAG_NAME` 配置为受信任分支或 Tag；
- `submitter 'release-manager'` 替换为真实 Jenkins 用户组；
- 真实企业使用通知、制品、监控和部署插件时，先在隔离 Jenkins 验证版本兼容性。

## 练习任务

1. 删除 Maven 环境，观察 Context and Tool Check 如何快速失败。
2. 让 Trivy 发现 HIGH 风险，观察并行阶段和报告归档行为。
3. 从 feature 分支选择 `prod`，确认分支门禁阻断。
4. 生产审批拒绝或超时，观察构建结果和证据。
5. 将 Deployment Handoff 接到 GitOps 提交，并把 Argo CD Sync/Health 结果写入构建描述。
6. 在 `post` 中接入企业通知，要求通知包含 Build URL、Commit、环境、候选制品和失败 Stage。

## 生产化改造清单

- [ ] 将 Trivy 文件扫描扩展为镜像扫描、SBOM 和签名验证；
- [ ] 接入 SonarQube `waitForQualityGate`；
- [ ] 将测试制品晋级为 Release 制品，不重新构建；
- [ ] 接入 Prometheus/SLO 发布后验证；
- [ ] 接入 ITSM 变更单和 ChatOps 通知；
- [ ] 将数据库迁移作为独立、可审计、可回滚的步骤；
- [ ] 为 Shared Library 和 Jenkinsfile 添加 Linter/Pipeline Unit 测试；
- [ ] 在隔离 Jenkins 中验证插件、Agent、凭据、恢复和回滚。
