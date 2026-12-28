# 26 企业案例：直接部署 Kubernetes

## 业务目标

Jenkins 在完成构建、扫描和镜像推送后，使用最小权限凭据将不可变镜像部署到指定 Kubernetes Namespace，等待滚动发布完成，并在失败时保存诊断信息和执行回滚。

## 流程

```text
验证 kubeconfig/context
  -> 校验 Namespace 和清单
  -> server-side dry-run / kubectl diff
  -> set image 或 apply
  -> rollout status
  -> Pod/Service/事件检查
  -> 失败时 rollout undo
```

## 直接部署与 GitOps 的选择

| 方式 | 优点 | 风险/限制 |
|---|---|---|
| Jenkins 直接部署 | 直观、接入快 | Jenkins 需要集群权限，配置漂移风险较高 |
| GitOps + Argo CD | 变更可审计、回滚清晰、职责分离 | 需要维护 GitOps 仓库和同步系统 |

测试环境可以直接部署用于快速验证；生产更建议 Jenkins 更新 GitOps 仓库，由 Argo CD 同步。

## 权限边界

- 测试和生产使用不同 kubeconfig/ServiceAccount。
- 只授予目标 Namespace 的 Deployment、Service、ConfigMap 等必要权限。
- 禁止把 cluster-admin Token 放进 Jenkins Credentials。
- Jenkins Agent 只允许访问 Kubernetes API、GitLab、Harbor 和必要 DNS。
- 发布前校验目标 Context、Namespace、应用名称，避免误操作其他集群。

## 发布验证

`kubectl apply` 返回成功不等于应用可用。必须等待 `rollout status`，检查 Pod Ready、Readiness Probe、Service Endpoint、事件、容器日志和业务健康接口。

## 运行前配置

- Agent 标签：`kubernetes-cli`。
- 工具：kubectl、helm（如使用）、curl。
- 凭据：`kubeconfig-test` 或等价短期凭据。
- 清单中的 Deployment 名称、容器名、Namespace 与 Jenkinsfile 保持一致。

## 常见问题

- kubeconfig 能连接但没有权限：检查 RBAC 和 Namespace。
- rollout 超时：检查镜像拉取、探针、资源配额、节点和事件。
- 镜像已推送但 Pod 使用旧版本：确认 set image 的容器名和 digest。
- 发布失败后没有回滚：在 `post { failure { ... } }` 中保存证据并执行受控回滚。

## 练习任务

在 `devsecops-ci` 部署示例应用，故意使用不存在的镜像观察失败事件，再恢复正确 digest 并验证滚动发布；最后测试 `rollout undo`。

## 官方资料

- https://www.jenkins.io/doc/pipeline/steps/kubernetes/
- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
