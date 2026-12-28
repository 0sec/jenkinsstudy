# 综合企业流水线

## 教学目标

把代码检出、预检、Kubernetes 清单校验、Trivy 安全扫描、Harbor 镜像构建、不可变 digest 获取和 GitOps 回写串成一条受控流水线，作为前面分场景课程的综合练习。

## 流程

```text
Checkout
  -> Preflight
  -> Validate and Security Scan
  -> Build and Push Image
  -> Resolve Immutable Digest
  -> Validate GitOps Image
  -> Commit GitOps Image
  -> Argo CD 接管部署与健康检查
```

## 使用前提

- Jenkins Agent 具备 `git`、`docker`、`kubectl`、`curl`、`sed` 和 Trivy。
- Jenkins Credentials 中配置 `harbor-robot`、`gitlab-https`。
- Agent 已配置 Harbor CA 证书，且能够访问 Harbor、GitLab 和 Kubernetes。
- `APP_DIR`、`MANIFEST_DIR` 和 `GITOPS_FILE` 与实际仓库结构一致。

## 重点观察

1. 镜像 tag 默认包含构建号和提交短 SHA，禁止使用 `latest`。
2. GitOps 清单写入镜像 digest，而不是可变 tag。
3. 安全扫描、清单渲染和依赖命令检查失败时立即停止。
4. Jenkins 只负责构建和 GitOps 交接，生产集群同步、健康检查和回滚由 Argo CD 及 Kubernetes 负责。
5. `PUSH_GITOPS` 用于教学演示；生产环境应增加分支保护、审批和变更审计。

## 关联课程

- [Docker/Harbor 能力](../../04-cicd-capabilities/20-docker-harbor/README.md)
- [Kubernetes 部署能力](../../04-cicd-capabilities/21-kubernetes/README.md)
- [安全门禁能力](../../04-cicd-capabilities/22-security-gates/README.md)
- [GitOps 企业案例](../../05-enterprise-cases/32-gitops-argocd/README.md)
- [健康检查与通知](../../05-enterprise-cases/40-healthcheck-notification/README.md)

## Script Path

`jenkins/07-capstone/51-enterprise-pipeline/Jenkinsfile`
