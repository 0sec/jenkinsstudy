# 22 企业级完整流水线

## 适用场景

本模块把前面基础语法组合成一条面向企业应用的 DevSecOps 流水线，适合 Java 服务、容器化应用和 Kubernetes 发布。它不是“复制后直接上线”的固定模板，而是展示阶段边界、凭据边界、证据边界和发布边界。

## 推荐阶段

```text
Checkout
  -> Preflight
  -> Build
  -> Unit Test
  -> SAST/SCA/Secret/IaC Scan
  -> Package and Archive
  -> Build Image
  -> Push Harbor
  -> Resolve Immutable Digest
  -> GitOps Commit or Approval
  -> Deploy/Argo CD Handoff
  -> Rollout and Health Check
```

## 每个阶段的职责

| 阶段 | 重点控制 | 证据 |
|---|---|---|
| Checkout | 固定分支和 Commit | Commit SHA |
| Preflight | 工具、证书、目录、权限 | 版本输出 |
| Build/Test | 可重复构建和测试结果 | JUnit、Jar |
| Security Scan | 门禁和例外 | Trivy/SAST 报告 |
| Image | 不可变 Tag/Digest | 镜像摘要 |
| GitOps/Deploy | 审批、最小权限、环境隔离 | Git Commit、发布记录 |
| Verify | Pod Ready、探针、回滚 | rollout、事件、日志 |

## 关键设计

- `skipDefaultCheckout(true)` 后显式控制源码来源。
- 使用 `withCredentials`，不把密码写进 Shell 或 Groovy 插值。
- 先扫描后发布，生产使用不可变 digest 而非 `latest`。
- GitOps 模式下 Jenkins 更新配置仓库，Argo CD 负责同步；直接部署时 Jenkins 只使用目标 Namespace 的最小权限。
- 所有发布记录应包含变更单、Commit、镜像 digest、扫描结果、审批人和回滚动作。

## 上线前必须替换

- Agent 标签：`linux-docker`、`security-scanner`、`kubernetes-cli`。
- Credentials ID：`gitlab-https`、`harbor-robot`、`kubeconfig-test`、`kubeconfig-prod`。
- GitLab、Harbor、Jenkins、Kubernetes API 地址和私有 CA。
- Maven/JDK/Trivy/kubectl/Docker 工具路径。
- 生产审批组、通知渠道、发布窗口和回滚策略。

## 常见失败点

- Jenkins Agent 没有 Docker、kubectl、Trivy 或 CA 证书。
- Harbor 只返回 Tag，没有正确解析 digest。
- 扫描报告没有归档，失败后无法复核门禁结果。
- Jenkins 直接使用 cluster-admin，导致 CI 凭据成为集群高权限入口。
- GitOps 更新和应用发布混在一个权限边界中，无法进行职责分离。

## 练习任务

先只运行 Checkout/Preflight，再接入测试和安全扫描；之后接入 Harbor 测试项目，最后用 dev Namespace 验证发布和回滚。每一步都保存日志、报告和镜像元数据。

## 关联文件

- `Jenkinsfile`
- `../../07-capstone/52-learning-lab-scenarios/Jenkinsfile`
- `../../DEVSECOPS-FULL-RUNBOOK.md`

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- https://www.jenkins.io/doc/book/pipeline/docker/
- https://www.jenkins.io/doc/book/pipeline/shared-libraries/
