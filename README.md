# 29 Kubernetes Agent 企业案例

## 业务目标

使用 Jenkins Kubernetes plugin 按需创建短生命周期 Agent Pod，构建结束后自动回收。这样可以弹性扩容、隔离工具链和权限，并避免长期维护大量静态构建服务器。

## 运行模型

```text
Jenkins Controller
      -> Kubernetes plugin 创建 Agent Pod
      -> jnlp/agent 容器连接 Controller
      -> builder/scanner 容器执行步骤
      -> 构建完成后 Pod 回收
```

## Pod 设计

- `jnlp` 容器负责 Jenkins Agent 连接。
- `builder` 容器负责 Maven/Node/Go 等构建。
- `scanner` 容器负责 Trivy/SAST/SCA。
- 每个容器配置 CPU/Memory requests 和 limits。
- 工作区使用 `emptyDir` 或受控 PVC，不共享宿主机敏感目录。

## 安全边界

- 使用专用 Namespace、ServiceAccount 和 RBAC。
- 不挂载宿主机 Docker Socket；镜像构建使用 Kaniko/BuildKit 等方案。
- NetworkPolicy 只允许 GitLab、Harbor、制品库、DNS 和必要的 Jenkins 通信。
- 设置 Pod Security Context、非 root 用户、只读根文件系统和丢弃 Linux capabilities。
- 不把生产 kubeconfig、长期 Token 和云厂商密钥放入所有 Agent Pod。

## 运行前配置

- Jenkins 安装 Kubernetes plugin 并配置 Cloud。
- Pod Template 与本目录 Jenkinsfile 使用的标签一致。
- 镜像仓库可被 Pod 访问，私有 CA 已注入。
- `namespace-rbac.yaml`、`egress-networkpolicy.yaml` 和 Kaniko 示例先在测试集群验证。

## 常见问题

- Pod Pending：检查资源配额、节点选择器、镜像拉取和 PVC。
- Agent 连接失败：检查 WebSocket、Jenkins URL、网络策略和证书。
- 构建找不到命令：确认命令执行的容器和容器内工具。
- Kaniko push 失败：检查 Harbor CA、robot 账号和 Secret 挂载。

## 练习任务

先运行 Agent Preflight，再加入 Maven 构建和 Trivy 扫描；故意删除 Harbor egress 规则观察网络失败，恢复规则后验证构建完成并自动回收 Pod。

## 关联清单

- `../../../k8s/learning-lab/11-devops/jenkins-agent/namespace-rbac.yaml`
- `../../../k8s/learning-lab/11-devops/jenkins-agent/egress-networkpolicy.yaml`
- `../../../k8s/learning-lab/11-devops/jenkins-agent/kaniko-e2e-pod.yaml`

## 官方资料

- https://www.jenkins.io/doc/pipeline/steps/kubernetes/
- https://www.jenkins.io/doc/book/using/using-agents/
