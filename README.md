# 33 企业案例：Kubernetes 部署失败与 Jenkins 自动回滚

## 业务目标

本案例专门练习“发布失败后怎么办”，而不是只演示成功部署：

```text
读取当前稳定镜像
  → set image 发布候选版本
  → rollout status
  → 成功：检查稳定状态
  → 失败：保存事件/日志
          → rollout undo
          → 等待旧版本恢复
          → 构建仍标记为失败，等待复盘
```

自动回滚的目的不是掩盖失败。即使回滚成功，本次 Jenkins 构建仍然失败，让监控、通知和变更记录能够触发后续处理。

## 前置条件

- Jenkins Agent 安装 kubectl，并配置 `withKubeConfig`；
- Jenkins 凭据 `kubeconfig-test` 只能操作测试 Namespace；
- 测试 Namespace 中存在 `sample-app-web` Deployment，容器名为 `web`；
- Deployment 至少已经有一个稳定的历史 revision；
- Script Path：`jenkins/05-enterprise-cases/37-kubernetes-failed-deploy-rollback/Jenkinsfile`。

不要在生产集群第一次运行本案例。回滚本身会改变集群状态，必须先确认 Namespace 和 Deployment 名称。

## 如何运行

首次可以把 `IMAGE_REF` 设置为一个不存在的镜像，例如：

```text
harbor.devsecops.test/devsecops/learning-web:does-not-exist
```

保持 `AUTO_ROLLBACK=true`，观察流水线：

1. 当前 Deployment 记录在 `previous-image.txt`；
2. `kubectl set image` 创建新 revision；
3. Pod 出现 `ImagePullBackOff` 或 rollout 超时；
4. Jenkins 收集 Deployment、Pod、Events 和日志；
5. Jenkins 执行 `kubectl rollout undo`；
6. 旧 revision 恢复 Ready；
7. Jenkins 仍以失败结束。

## 为什么失败后仍要让构建失败

如果回滚成功后把 Jenkins 构建标记为成功，团队会误以为候选版本已经发布，发布失败率也会被掩盖。正确状态应该同时表达：

- 当前环境已经恢复到稳定版本；
- 本次候选发布失败，需要调查和复盘。

## 故障诊断证据

失败分支收集：

- `kubectl describe deployment`；
- Pod 列表和节点分布；
- 最近 Events；
- 相关 Pod 日志；
- `previous-image.txt`；
- rollout history。

在生产系统中还应附加业务健康检查、监控错误率、变更单和通知信息。

## 回滚边界

`kubectl rollout undo` 只能回滚 Deployment 的 Pod 模板版本，不能自动撤销：

- 数据库 schema 变更；
- 外部配置修改；
- Secret 轮换；
- 消息格式变化；
- 已经发生的业务写入。

应用回滚前要保证数据库迁移向后兼容。对于 GitOps 环境，应优先回滚 Git commit 或镜像 digest，让 Argo CD 重新同步，而不是让 Jenkins 和 Argo CD 同时修改同一个 Deployment。

## 练习任务

1. 用不存在的镜像触发自动回滚。
2. 设置 `AUTO_ROLLBACK=false`，观察失败版本如何保留，以及人工如何执行 `kubectl rollout undo`。
3. 把 readinessProbe 改成错误路径，区分镜像拉取失败和应用未 Ready。
4. 将回滚结果发送到企业通知系统，并记录候选镜像、旧镜像和失败原因。
5. 将该案例改为 GitOps：失败时创建回滚 MR，而不是直接执行 `kubectl rollout undo`。

## 思考题与参考答案

### 问题 1：为什么不能只执行 `kubectl rollout undo`，不收集日志？

参考答案：undo 只能恢复版本，不能解释为什么候选版本失败。没有 Events、日志和镜像信息，团队无法修复根因，下一次发布还会重复失败。

### 问题 2：为什么回滚成功后 Jenkins 仍然失败？

参考答案：回滚成功代表环境恢复，不代表候选版本发布成功。构建失败能保留真实发布结果并触发告警和复盘。

### 问题 3：什么时候不应该自动回滚？

参考答案：数据库不可逆迁移、外部副作用已发生、回滚版本与数据格式不兼容，或需要人工判断时，不应盲目自动回滚，应进入人工处置流程。
