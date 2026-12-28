# 20 Kubernetes 部署

## Jenkins 在 Kubernetes 发布中的角色

Jenkins 可以直接调用 `kubectl`/Helm，也可以只更新 GitOps 仓库让 Argo CD 同步。直接部署简单直观，但 Jenkins 需要集群访问权限；GitOps 更容易审计和回滚，生产环境通常优先采用。

## 直接部署的基本流程

```text
获取 kubeconfig/短期凭据 -> 校验 Context 和 Namespace
-> kubectl diff/dry-run -> apply/set image -> rollout status
-> Service/Ingress/Pod 健康检查 -> 失败时 rollout undo
```

## 凭据与上下文

```groovy
withKubeConfig([credentialsId: 'kubeconfig-test', namespace: 'devsecops-ci']) {
    sh '''
        set -eu
        kubectl config current-context
        kubectl apply --server-side --dry-run=server -f k8s/
        kubectl apply -f k8s/
        kubectl rollout status deployment/learning-web --timeout=180s
    '''
}
```

如果没有 Kubernetes 插件，也可以使用 `withCredentials([file(...)])` 临时设置 `KUBECONFIG`，但要确保文件在构建结束后清理。

## 权限边界

Jenkins ServiceAccount 只授予目标 Namespace 的 Deployment、Service、ConfigMap 等最小权限；生产和测试使用不同凭据，禁止使用 cluster-admin。Agent 的 NetworkPolicy 只允许访问 GitLab、Harbor、Kubernetes API 和 DNS 等必要目标。

## 发布验证与回滚

- 先校验镜像 digest、Namespace、Deployment 名称和副本数。
- 使用 `kubectl diff` 或 server-side dry-run 预览变更。
- 等待 `rollout status`，再检查 Pod Ready、探针、事件和服务端点。
- 失败时保存事件和日志，再执行 `kubectl rollout undo` 或恢复 GitOps 提交。

## 常见误区

- 在 Jenkinsfile 中硬编码 kubeconfig。
- 只执行 `kubectl apply`，不等待实际发布结果。
- 使用 `latest` 导致回滚时无法确认版本。
- 让生产发布绕过 Git 评审和变更审计。

## 练习任务

在 `devsecops-ci` Namespace 部署示例应用，分别测试 dry-run、发布、健康检查和回滚，并保存每次发布的镜像 digest。

## 官方资料

- https://www.jenkins.io/doc/pipeline/steps/kubernetes/
- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
