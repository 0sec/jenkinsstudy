# 场景 02：容器制品——构建并推送 Harbor

## 学习目标

这一关在场景 01 的基础上增加容器制品发布：

- 认识 Dockerfile、构建上下文和镜像 tag；
- 使用 Jenkins Credentials Binding 登录 Harbor；
- 把构建结果推送到 `devsecops/learning-web`；
- 理解为什么 tag 要包含 Jenkins 构建号和 Git commit。

## 前置条件

- Jenkins Agent 有 Docker CLI，并且能连接 Docker daemon；
- Agent 能访问 `harbor.devsecops.test`，并信任本地 Caddy CA；
- Jenkins 中存在 `harbor-robot`（Username with password）；
- Harbor Robot Account 至少拥有目标项目的 push 权限；
- Jenkinsfile 路径为 `jenkins/07-capstone/52-learning-lab-scenarios/54-container-build-push/Jenkinsfile`。

本场景不需要 Kubernetes 权限，也不会修改 GitOps 清单。

## 执行流程

```text
Checkout
   ↓
Prepare Image Reference：BUILD_NUMBER + Git SHA
   ↓
Docker build
   ↓
docker push Harbor
```

运行完成后在 Harbor 中确认：

```text
devsecops/learning-web:<构建号>-<提交短 SHA>
```

不要用 `latest` 作为教学默认 tag，因为它不能表示唯一一次构建。

## 教师讲解：构建上下文

本场景使用：

```bash
docker build \
  --file devsecops-pipeline/sample-app/Dockerfile \
  --tag harbor.devsecops.test/devsecops/learning-web:<tag> \
  devsecops-pipeline/sample-app
```

最后的 `devsecops-pipeline/sample-app` 是构建上下文。Dockerfile 中的 `COPY index.html` 和 `COPY nginx.conf` 会从这个上下文根目录寻找文件。如果把仓库根目录 `.` 作为上下文，文件不在根目录，就会出现 `COPY failed`。

## 故障练习

1. 把构建命令最后的上下文改成 `.`，观察 `COPY failed`，再恢复为 `sample-app`。
2. 使用没有 push 权限的 Harbor 凭据，区分 `docker login` 成功和 `docker push` 成功的差异。
3. 把 `IMAGE_TAG` 改成 `latest`，讨论为什么生产发布不应依赖可变 tag。
4. 临时修改 Dockerfile 的基础镜像地址，观察基础镜像拉取失败与应用文件错误的日志差异。

## 思考题与参考答案

### 问题 1：为什么凭据不直接写在 `docker login` 命令中？

参考答案：明文凭据会进入 Jenkinsfile、Git 历史或进程参数。Credentials Binding 能在步骤中临时注入，并由 Jenkins 尝试掩码处理。

### 问题 2：镜像 push 成功是否等于 Kubernetes 能拉取？

参考答案：不等于。集群节点还需要能解析和访问 Harbor，并配置正确的 `imagePullSecrets`；网络、证书、架构和仓库权限都可能导致 `ImagePullBackOff`。

### 问题 3：为什么场景 02 不直接部署？

参考答案：制品发布和集群部署是两个权限边界。先验证 Harbor 中有正确镜像，再在场景 03 练习直接部署，在场景 05 练习 GitOps 部署。

## 清理

根据 Harbor 的保留策略删除本场景产生的测试 tag。不要删除其他实验或生产镜像；清理前先确认 tag 是否被 Kubernetes 或 Argo CD 使用。
