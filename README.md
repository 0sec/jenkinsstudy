# 场景 03：直接部署 Kubernetes——apply、rollout 和排障

## 学习目标

这一关让 Jenkins 直接调用 Kubernetes API，学习完整的“构建—部署—验证”闭环：

- 用临时目录渲染镜像引用，避免直接修改源码清单；
- 使用 `kubectl apply --dry-run=server` 先做 API Server 校验；
- 观察 Deployment rollout，而不是只看 `kubectl apply` 返回成功；
- rollout 失败时自动收集 Deployment、Pod 和日志信息。

## 前置条件

- 完成场景 02 的 Docker 和 Harbor 配置；
- Jenkins 安装 Kubernetes CLI/Config File Provider 等相应插件，使 `withKubeConfig` 可用；
- Jenkins 中存在 `kubeconfig-learning-lab`；
- 该 kubeconfig 的身份只能操作实验 Namespace `namespace-k8s-lab`；
- 集群已有 Harbor pull secret `harbor-pull`；
- Script Path 设置为 `jenkins/07-capstone/52-learning-lab-scenarios/55-kubernetes-direct-deploy/Jenkinsfile`。

这是教学用的直接部署模式。生产中不建议给构建 Jenkins 过大的集群写权限；场景 05 会改用 GitOps，把部署权限交给 Argo CD。

## 执行流程

```text
Checkout
   ↓
构建并推送 Harbor
   ↓
临时渲染 Deployment + Service
   ↓
kubectl apply --dry-run=server
   ↓
kubectl apply
   ↓
rollout status + get deployment/pods/service
```

## 教师讲解

### 为什么不直接 `sed` 修改 Git 文件

流水线把 Deployment 和 Service 复制到临时目录，只在临时目录中注入 `IMAGE_REF`。这样工作区中的清单不会产生发布副作用，也不会把一次性镜像 tag 自动提交回 Git。

### 为什么 `apply` 成功还要 `rollout status`

`kubectl apply` 只说明 API Server 接收了对象，不代表 Pod 已经拉取镜像、通过探针并开始提供服务。`rollout status` 才是对 Deployment 发布过程的等待检查。

### 为什么使用 server dry-run

`kubectl kustomize` 只能证明文件可被渲染；`--dry-run=server` 会让 API Server 进行字段、版本、Admission 和部分策略校验，但不会持久化对象。它仍然需要 kubeconfig、RBAC 和可访问的 API Server。

## 故障练习

1. 把 `IMAGE_REF` 改成不存在的镜像，观察 `ImagePullBackOff` 和 rollout 超时。
2. 把 Deployment 的容器端口或 readinessProbe 改错，观察 Pod Running 但 rollout 不完成的情况。
3. 使用没有 Namespace 写权限的 kubeconfig，区分认证成功和授权失败。
4. 暂时删除 `harbor-pull`，观察镜像仓库认证问题如何体现到 Pod Events。

推荐排障顺序：

```powershell
kubectl get deployment,pod -n namespace-k8s-lab
kubectl describe pod <pod-name> -n namespace-k8s-lab
kubectl get events -n namespace-k8s-lab --sort-by=.lastTimestamp
kubectl logs <pod-name> -n namespace-k8s-lab
```

## 思考题与参考答案

### 问题 1：为什么 Jenkins 需要集群写权限？

参考答案：因为本场景由 Jenkins 直接执行 `kubectl apply`。这也是它的安全缺点；应将权限限制到目标 Namespace，生产环境更适合使用 GitOps 控制器处理部署。

### 问题 2：为什么镜像使用 tag 而不是 digest？

参考答案：为了让初学者先看懂“构建 tag—部署 tag”的链路。生产发布应在 Harbor 推送后解析 digest，再使用 digest；场景 05 会练习这个做法。

### 问题 3：rollout 超时时应该立即重新 apply 吗？

参考答案：不应该。先查看 Deployment、ReplicaSet、Pod Events、镜像拉取状态、探针和日志；盲目重复 apply 通常不会解决根因，还可能掩盖发布历史。

## 清理

```powershell
kubectl delete -k .\k8s\learning-lab\11-devops\sample-app --ignore-not-found
```

清理前确认没有 Argo CD Application 正在管理同一路径，否则对象可能被重新创建。
