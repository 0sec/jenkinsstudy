# Jenkins CI/CD 教学实验：从 GitLab 到 Harbor，再到 Kubernetes

## 分场景学习路径

根目录的 [`Jenkinsfile`](Jenkinsfile) 是把所有能力串起来的综合实战。建议先按下面的场景逐步学习，再运行综合实战：

| 场景 | 目录 | 教学重点 | 主要新增依赖 |
|---|---|---|---|
| 53 | [`53-basic-ci`](53-basic-ci) | Checkout、Maven 测试、JUnit 报告、构建产物 | JDK 17、Maven |
| 54 | [`54-container-build-push`](54-container-build-push) | Docker 构建、镜像 tag、Harbor 凭据和推送 | Docker、`harbor-robot` |
| 55 | [`55-kubernetes-direct-deploy`](55-kubernetes-direct-deploy) | 渲染清单、`kubectl apply`、rollout 和失败排查 | kubectl、Kubeconfig、集群写权限 |
| 56 | [`56-security-gate`](56-security-gate) | Trivy 文件系统扫描、Kubernetes 配置扫描、安全门禁 | Trivy |
| 57 | [`57-gitops-argocd`](57-gitops-argocd) | digest 固化、GitOps 提交、Argo CD 交接 | `gitlab-https`、Argo CD |
| 综合 | [根目录 Jenkinsfile](Jenkinsfile) | 扫描 + 构建 + digest + GitOps 的完整发布链路 | 上述能力组合 |

每个场景都包含独立的 `Jenkinsfile` 和教学 README。不要一开始就把所有凭据、Docker Socket 和 Kubernetes 集群权限都交给 Jenkins；先完成低权限场景，再按发布边界逐步增加权限。

## 实验定位

本实验把 `k8s/learning-lab/11-devops` 中的 `sample-app` 接入 Jenkins，练习一条最小但完整的 DevSecOps 流水线：

```text
GitLab checkout
      ↓
Kubernetes 清单校验 + Trivy 扫描
      ↓
Docker 构建并推送 Harbor
      ↓
解析 Harbor 的不可变 digest
      ↓
回写 GitOps Deployment 并推送 GitLab
      ↓
Argo CD 观察到 Git 变化后同步 Kubernetes
```

Jenkins 负责构建、测试和提交 GitOps 变更；Argo CD 负责把 Git 中的期望状态同步到集群。这样 Jenkins 不需要持有直接修改业务 Namespace 的集群权限，发布记录也能在 Git 中审查和回滚。

> 本实验的 Jenkinsfile 是教学模板。Jenkins、Harbor、GitLab、Argo CD、DNS、证书和 Agent 工具是否已经就绪，需要按本机环境逐项确认；本文件没有宣称这些外部组件当前一定可用。

## 学习目标

- 能解释 Declarative Pipeline 中 `parameters`、`environment`、`stage`、`when` 和 `post` 的作用；
- 能区分构建上下文、Dockerfile 路径、镜像 tag 和镜像 digest；
- 能把高危/严重级别的文件和 Kubernetes 配置扫描接入流水线；
- 能理解 Harbor tag 到 immutable digest 的转换；
- 能说明为什么 GitOps 流程使用 Git 提交作为部署触发，而不是让 Jenkins 直接 `kubectl apply`；
- 能从 Jenkins 日志、Harbor、Git 提交、Argo CD 和 Pod Events 逐层定位发布失败。

## 文件关系

```text
jenkins/
├── Jenkinsfile                         # 本实验的 Jenkins Pipeline
└── README.md                           # 本教学文档

devsecops-pipeline/sample-app/
├── Dockerfile                          # 非 root Nginx 运行镜像
├── index.html
└── nginx.conf

k8s/learning-lab/11-devops/sample-app/
├── deployment.yaml                     # Jenkins 回写其中的 image 字段
├── service.yaml
└── kustomization.yaml
```

## 前置条件

### Jenkins 插件

至少准备以下能力：

| 能力 | 用途 |
|---|---|
| Pipeline | 执行 Declarative Jenkinsfile |
| Git | 执行 `checkout scm` |
| Credentials Binding | 将 GitLab 和 Harbor 凭据注入步骤 |
| JUnit（可选） | 本实验的静态 Web 应用没有测试报告，后续扩展 Java/Python 项目时使用 |

### Jenkins Agent 工具

Jenkinsfile 默认假设 Agent 上存在：

| 工具或文件 | 说明 |
|---|---|
| `git` | 拉取源码和推送 GitOps 提交 |
| Docker CLI 和可用的 Docker daemon | 构建、推送镜像；可以是 Docker Socket、远程 daemon 或替代构建器 |
| `kubectl` | 执行 Kustomize 渲染，不直接改变集群；如要追加 API dry-run，需要 Agent 能读取 kubeconfig |
| `curl`、`sed`、`base64` | 访问 Harbor、渲染清单和构造临时认证头 |
| `/opt/trivy/trivy` | 文件系统和 Kubernetes 配置扫描器 |
| `/usr/local/share/ca-certificates/devsecops-caddy-root.crt` | 访问本地 HTTPS GitLab/Harbor 的 CA；路径不同时修改 Jenkinsfile |

如果 Agent 使用 Kubernetes Pod，优先使用 Kaniko、BuildKit 或远程构建服务，避免把宿主机 Docker Socket 直接暴露给 Jenkins。仓库中 `k8s/learning-lab/11-devops/jenkins-agent/` 已有 Jenkins Agent、Kaniko 和 Egress NetworkPolicy 的教学素材，可作为下一步改造方向。

### Jenkins 凭据

在 Jenkins 中创建凭据，凭据值不要写入 Git：

| Credential ID | 类型 | 最小用途 |
|---|---|---|
| `harbor-robot` | Username with password | 登录 `harbor.devsecops.test`，推送 `devsecops/learning-web` 并读取 manifest digest |
| `gitlab-https` | Username with password | 将 GitOps 提交推送到 GitLab；Token 只授予目标项目的必要写权限 |

凭据 ID 必须与 Jenkinsfile 中的 `HARBOR_CREDENTIALS_ID` 和 `GITLAB_CREDENTIALS_ID` 一致。Jenkinsfile 只引用 ID，不保存密码或 Token。

## 配置 Jenkins Pipeline 任务

1. 创建 Pipeline 或 Multibranch Pipeline 任务。
2. SCM 选择此 GitLab 仓库，并配置仓库凭据。
3. 如果 Jenkinsfile 保持在本目录，将 Pipeline 的 **Script Path** 设置为 `jenkins/07-capstone/52-learning-lab-scenarios/Jenkinsfile`。
4. 确认任务 checkout 的分支与参数 `GIT_REF` 一致；默认示例使用 `devsecops`。
5. 如果使用 GitLab Webhook，可以在任务中配置触发器；本 Jenkinsfile 不强制 `pollSCM`，避免 Webhook 和轮询重复触发。

首次运行建议把 `PUSH_GITOPS` 设为 `false`，先验证 checkout、扫描、构建、Harbor 推送和 digest 解析。确认输出正确后，再设为 `true` 测试 GitOps 提交。

## 流水线逐阶段讲解

### 1. Checkout

```groovy
skipDefaultCheckout(true)
checkout scm
```

关闭 Declarative Pipeline 的隐式 checkout，再显式执行 `checkout scm`，是为了让教学步骤清晰。`deleteDir()` 只清理当前 Jenkins workspace，不会删除 GitLab 数据。

### 2. Preflight

这一阶段检查目录、文件、命令和 CA 是否存在，并打印 Git commit、Docker 客户端、kubectl 客户端和 Trivy 版本。它把“Agent 没装工具”和“业务构建失败”分开，排障时更容易判断问题层次。

### 3. Validate and Security Scan

流水线先执行 Kustomize 渲染：

```bash
kubectl kustomize k8s/learning-lab/11-devops/sample-app > rendered-kustomization.yaml
```

这里不连接 Kubernetes API Server，也不会创建或修改 Kubernetes 对象，因此 Jenkins Agent 不需要持有集群 kubeconfig。若团队希望增加 API schema 校验，并且 Agent 已配置可读 kubeconfig，可以额外执行 `kubectl apply --dry-run=client`；它仍不会改变集群，但会受 kubeconfig 和 API 版本影响。随后执行两类 Trivy 检查：

- `trivy fs`：扫描应用构建上下文中的依赖、配置和潜在 Secret；
- `trivy config`：扫描 Kubernetes YAML 配置。

示例对 `HIGH,CRITICAL` 使用 `--exit-code 1`，发现问题会阻断后续镜像发布。学习时可以先把结果保存为报告，再根据团队风险接受流程决定是否允许例外；不要为了让流水线“变绿”而永久关闭扫描。

### 4. Prepare Image Reference

默认镜像 tag 为：

```text
BUILD_NUMBER-提交短 SHA
```

例如 `18-a1b2c3d4e5f6`。这种 tag 便于从 Harbor 反查 Jenkins 构建和源代码版本；流水线禁止使用 `latest`，避免同一个 tag 指向多个内容。

### 5. Build and Push Image

关键命令是：

```bash
docker build \
  --file devsecops-pipeline/sample-app/Dockerfile \
  --tag harbor.devsecops.test/devsecops/learning-web:<tag> \
  devsecops-pipeline/sample-app
```

最后一个参数是构建上下文。Dockerfile 中的 `COPY index.html /opt/app/index.html` 和 `COPY nginx.conf /opt/app/nginx.conf` 都要求这两个文件位于上下文根目录。因此不能把仓库根目录 `.` 作为本应用的上下文，否则会得到 `COPY failed: file not found`。这是本模板相对早期示例的一个重要修正。

### 6. Resolve Immutable Digest

tag 是人类友好的别名，digest 才是内容的不可变标识。Jenkins 通过 Harbor Registry API 读取 `Docker-Content-Digest`，生成类似下面的引用：

```text
harbor.devsecops.test/devsecops/learning-web@sha256:<digest>
```

发布 Kubernetes 工作负载时使用 digest，可以避免 tag 被覆盖后出现“同一个 tag 实际运行内容不同”的问题。

### 7. Validate GitOps Image

Jenkins 将 Deployment 的 `image` 临时渲染为 digest，并在临时目录中再次执行 Kustomize 渲染。这个阶段只验证将要提交的内容，不会直接部署，也不会污染工作区中的原始清单。

### 8. Commit GitOps Image

只有 `PUSH_GITOPS=true` 时才执行。流水线把 digest 写回：

```text
k8s/learning-lab/11-devops/sample-app/deployment.yaml
```

然后创建 Git 提交并推送到 `GIT_REF`。GitLab Token 通过 Jenkins Credentials Binding 注入，日志中不应出现明文 Token。

### 9. GitOps Handoff

这一阶段只输出交接信息，不伪造“已经部署成功”的结论。若 Argo CD Application 的 `repoURL`、`targetRevision` 和 `path` 与本仓库一致，Argo CD 才会继续同步并报告 Kubernetes 健康状态。真正的部署结果要到 Argo CD 和集群中观察。

## 第一次运行后的观察命令

在能够访问实验集群的管理终端执行：

```powershell
# 查看最近一次 GitOps 提交
git log -1 --oneline -- k8s/learning-lab/11-devops/sample-app/deployment.yaml

# 查看 Kubernetes 对象和滚动发布状态
kubectl get deployment,pods,svc -n namespace-k8s-lab -l app.kubernetes.io/name=sample-app-web
kubectl rollout status deployment/sample-app-web -n namespace-k8s-lab --timeout=120s

# 发布失败时先看 Pod 事件和日志
kubectl describe pod -n namespace-k8s-lab -l app.kubernetes.io/name=sample-app-web
kubectl get events -n namespace-k8s-lab --sort-by=.lastTimestamp
kubectl logs -n namespace-k8s-lab -l app.kubernetes.io/name=sample-app-web --all-containers=true
```

观察顺序建议保持为：Jenkins 阶段 → Harbor 镜像和 digest → Git commit → Argo CD sync/health → Deployment/Pod → Service/Endpoint。不要只看到 Jenkins 成功就认定业务已经可用。

## 常见故障排查

| 现象 | 首要检查 | 常见原因 |
|---|---|---|
| `command not found` | Jenkins Agent 镜像和节点工具路径 | Agent 没有 Docker、kubectl 或 Trivy |
| `COPY failed` | Jenkinsfile 的 `docker build` 最后一个参数 | 构建上下文用了仓库根目录，而不是 `sample-app` |
| Docker 登录失败 | Harbor 地址、Robot Account、CA | 凭据 ID 错误、Robot 权限不足或证书不受信 |
| Trivy 返回非零 | Jenkins 控制台中的具体规则 | HIGH/CRITICAL 漏洞、配置问题或疑似 Secret |
| Harbor 返回 401 | `harbor-robot` 权限 | Robot Account 没有目标项目的 push/read 权限 |
| digest 解析为空 | Harbor Registry 响应头和 CA | 镜像没有成功推送、访问的不是目标 tag 或 TLS 失败 |
| Git push 返回 401/403 | `gitlab-https` 的 Token 权限和目标分支 | Token 无写权限、分支受保护或 `GIT_REF` 不匹配 |
| Jenkins 成功但 Pod 没更新 | Git commit、Argo CD Application | Argo CD 没监视正确分支/路径，或同步被暂停 |
| `ImagePullBackOff` | `kubectl describe pod` | 集群没有 `harbor-pull`、镜像 digest 错误或节点无法访问 Harbor |
| Pod 未 Ready | readinessProbe、容器日志、Events | Nginx 配置、端口、文件权限或安全上下文不匹配 |

## 回滚练习

GitOps 模式的首选回滚是回滚 Git 提交，而不是在集群里手工修改 Deployment：

```powershell
git log --oneline -- k8s/learning-lab/11-devops/sample-app/deployment.yaml
git revert <发生问题的提交>
git push origin devsecops
```

随后等待 Argo CD 同步旧的镜像 digest，并重新观察：

```powershell
kubectl rollout status deployment/sample-app-web -n namespace-k8s-lab --timeout=120s
kubectl get deployment sample-app-web -n namespace-k8s-lab -o jsonpath='{.spec.template.spec.containers[0].image}'; echo
```

`kubectl rollout undo` 适合没有 GitOps 控制器的演示场景；当 Argo CD 开启自动同步和自愈时，集群中的手工回滚可能会被 Git 状态再次覆盖。

## 思考题与参考答案

### 问题 1：为什么要把扫描放在构建和推送之前？

参考答案：先扫描可以尽早阻断高风险变更，避免把不应发布的内容推送到 Harbor。实际项目也可能在镜像构建后增加镜像扫描，因为文件系统扫描和镜像层扫描覆盖面不同。

### 问题 2：为什么 Kubernetes 清单使用 digest，而不是 `:latest`？

参考答案：`latest` 可以被重新推送，无法唯一对应一次构建；digest 由镜像内容决定，能让 Git 提交、镜像和集群运行内容形成可追溯关系。

### 问题 3：Kustomize 渲染成功是否证明集群一定能部署成功？

参考答案：不能。它主要证明清单可以被组合和渲染。真正部署还受 API Server、RBAC、调度资源、镜像拉取、CNI、Admission 和探针等影响。

### 问题 4：为什么这个 Jenkinsfile 不直接执行 `kubectl apply`？

参考答案：GitOps 模式把部署权限和构建权限分离，并以 Git 作为审计和期望状态来源。Jenkins 只推送 Git 变更，Argo CD 在受控环境中完成同步。

### 问题 5：为什么 `PUSH_GITOPS=false` 仍然会构建并推送镜像？

参考答案：这个参数只控制是否回写 GitOps 清单，便于第一次运行验证构建和 Harbor。若连镜像推送也不希望发生，应再增加独立的 `PUSH_IMAGE` 参数或在测试阶段使用本地 tag。

### 问题 6：Git push 成功但应用没有变化，应该先看什么？

参考答案：先确认提交确实修改了 Deployment 的 `image`，再检查 Argo CD Application 的仓库、分支和路径，最后查看 Argo CD sync/health、Deployment rollout 和 Pod Events。不要直接假设是 Kubernetes 问题。

## 进阶练习

1. 给流水线增加镜像构建后的 `trivy image` 扫描，并设置独立的严重级别门禁。
2. 将 Docker Socket 构建改为 Kaniko 或 BuildKit，并使用 `k8s/learning-lab/11-devops/jenkins-agent/` 中的网络策略限制 Agent 出站范围。
3. 增加 `staging` 和 `production` 两个 GitOps 目录，在生产阶段加入 Jenkins `input` 审批或使用 Argo CD Project/Sync Window 控制发布。
4. 将 `kubectl` dry-run 升级为集群内的 admission 校验，并比较客户端校验、服务器校验和实际调谐的差异。
5. 生成 SBOM 并把构建元数据、Git commit、镜像 digest 和部署结果关联到制品或审计系统。

## 清理

本实验的流水线不会自动删除 Harbor 镜像或 Kubernetes 工作负载。需要清理实验应用时，先确认 Argo CD 是否开启自动同步，再按环境执行：

```powershell
kubectl delete -k .\k8s\learning-lab\11-devops\sample-app --ignore-not-found
```

如果 Argo CD 仍然管理该路径，手工删除的对象可能会被重新创建；应先暂停或删除对应的 Argo CD Application，并遵守当前实验环境的清理约定。

