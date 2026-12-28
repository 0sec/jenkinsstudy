# 40 安全案例：IaC 与 Kubernetes 配置门禁

## 防护目标

IaC（Infrastructure as Code）门禁在部署前检查 Kubernetes 配置风险：

- privileged、hostNetwork、hostPath 和 root 运行；
- 缺少资源 requests/limits；
- 不安全的 Service 暴露；
- 镜像使用可变 tag；
- 缺少探针、securityContext 或 NetworkPolicy；
- 错误的 API 版本和 Kustomize 组合。

## 流程

```text
kubectl kustomize 渲染
        ↓
Trivy config 扫描
        ↓
HIGH/CRITICAL 阻断
        ↓
归档渲染结果和 SARIF
```

## 前置条件

- Agent 有 kubectl 和 `/opt/trivy/trivy`；
- 不需要 kubeconfig，因为本案例只做本地 Kustomize 渲染和配置扫描；
- Script Path：`jenkins/05-enterprise-cases/44-iac-k8s-gate/Jenkinsfile`。

## 企业最佳实践

- 客户端渲染、schema 校验、IaC 安全扫描和集群 Admission 是不同层次，不可互相替代；
- 生产前使用 `kubectl apply --dry-run=server` 或隔离集群校验 CRD/Admission；
- Kyverno/OPA/Gatekeeper 在集群侧再次执行不可绕过的策略；
- 不把例外写成永久白名单，应绑定 Namespace、资源、责任人、期限和原因；
- 把渲染后的清单和扫描报告作为发布证据，但注意过滤 Secret。

## 故障练习

1. 临时加入 privileged 容器，观察 IaC 门禁。
2. 把镜像改成 `latest`，讨论可追溯性风险。
3. 删除资源限制或 readinessProbe，观察规则结果。
4. 让 kustomization 引用不存在文件，区分渲染失败和安全发现。

## 思考题

### 问题 1：为什么本地渲染成功还要 Admission？

参考答案：本地渲染主要是文件组合和语法；Admission 了解当前集群版本、CRD、Namespace 标签和组织策略，属于部署时强制边界。
