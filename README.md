# 场景 05：GitOps 发布——digest、提交和 Argo CD

## 学习目标

这是分场景学习的高级关：

- 将 Harbor tag 转换为 immutable digest；
- 只修改 GitOps Deployment 的 `image` 字段；
- 通过 Git 提交触发 Argo CD，而不是让 Jenkins 直接修改集群；
- 理解 Jenkins 成功、Git push 成功、Argo CD 同步成功和 Pod Ready 是四个不同结果。

## 前置条件

- 完成场景 02 的 Docker/Harbor 配置；
- Jenkins 中存在 `harbor-robot` 和 `gitlab-https`；
- Agent 有 Docker、curl、awk、sed、base64，并信任 Harbor CA；
- Argo CD Application 指向本仓库的 `devsecops` 分支和 `k8s/learning-lab/11-devops/sample-app` 路径；
- Script Path 设置为 `jenkins/07-capstone/52-learning-lab-scenarios/57-gitops-argocd/Jenkinsfile`。

本场景不需要 Jenkins 的 Kubernetes 写权限。Argo CD 使用自己的身份和权限同步集群。

## 执行流程

```text
构建并推送 learning-web:<tag>
          ↓
读取 Docker-Content-Digest
          ↓
写入 learning-web@sha256:<digest>
          ↓
git commit + git push
          ↓
Argo CD sync / health
          ↓
Kubernetes rollout
```

第一次运行建议将 `PUSH_GITOPS` 设为 `false`，确认 Harbor 和 digest 解析无误，再设置为 `true`。

## 教师讲解：四个成功状态

| 状态 | 说明 | 下一步 |
|---|---|---|
| Jenkins build 成功 | 脚本步骤通过 | 检查是否真的推送了镜像 |
| Harbor push 成功 | tag 已进入仓库 | 检查 digest 是否与镜像一致 |
| Git push 成功 | GitOps 期望状态已改变 | 检查 Argo CD 是否监视相同分支和路径 |
| Argo CD Healthy | 控制器同步且资源健康 | 继续检查业务 Service、流量和指标 |

不要把第一行当成最后一行。发布链路中任意一个边界都可能失败。

## 为什么使用 digest

tag 是可移动的名字，digest 是内容的哈希标识：

```text
harbor.devsecops.test/devsecops/learning-web:42-a1b2c3d4e5f6
harbor.devsecops.test/devsecops/learning-web@sha256:<不可变内容摘要>
```

GitOps 清单使用第二种形式，便于审计“这次发布到底运行了什么镜像”。

## 故障练习

1. 把 Argo CD Application 的 `targetRevision` 改成另一个分支，观察 Git push 成功但集群没有变化。
2. 让 `gitlab-https` 只有读权限，观察提交成功而 push 失败的边界。
3. 修改 Harbor 地址或 CA 路径，区分 TLS 失败、认证失败和 manifest 不存在。
4. 在 GitOps 提交后故意让 readinessProbe 失败，观察 Argo CD 同步成功但应用不健康的情况。

## 回滚练习

GitOps 首选通过 Git 回滚：

```powershell
git log --oneline -- k8s/learning-lab/11-devops/sample-app/deployment.yaml
git revert <有问题的 GitOps 提交>
git push origin devsecops
```

然后观察 Argo CD 重新同步旧 digest，并检查：

```powershell
kubectl rollout status deployment/sample-app-web -n namespace-k8s-lab --timeout=120s
kubectl get deployment sample-app-web -n namespace-k8s-lab -o jsonpath='{.spec.template.spec.containers[0].image}'; echo
```

## 思考题与参考答案

### 问题 1：为什么 GitOps 模式不需要 Jenkins 的 Kubernetes 写权限？

参考答案：Jenkins 只提交 Git 期望状态，Argo CD 控制器使用自己的 ServiceAccount 读取 Git 并写入集群。这样构建权限和部署权限分离，审计边界更清晰。

### 问题 2：Git 提交成功但 Argo CD 没同步，先查什么？

参考答案：先检查 Application 的 repoURL、targetRevision、path 和同步状态，再检查 Argo CD 是否能访问 GitLab、是否暂停同步或被 Sync Window 阻断。

### 问题 3：为什么回滚 Git commit 比手工 `kubectl set image` 更适合 GitOps？

参考答案：手工修改会偏离 Git 期望状态，可能被自愈机制覆盖；回滚 Git commit 同时保留审计记录，也能让控制器稳定地恢复到目标版本。

## 清理

如果 Argo CD 仍在管理 Application，先按 Argo CD 的资源管理流程暂停或删除 Application，再清理 Kubernetes 资源。不要直接删除被自愈策略管理的 Deployment。
