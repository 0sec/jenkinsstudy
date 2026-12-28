# 36 企业案例：发布后健康检查与成功/失败通知

## 业务目标

部署完成不是发布完成。发布必须经过三层确认：

```text
kubectl apply/set image 接受对象
        ↓
Deployment rollout Ready
        ↓
Service HTTP 健康检查通过
        ↓
保存状态和 Events → 通知成功/失败
```

本案例使用 `kubectl port-forward service` 从 Jenkins Agent 访问实验 Service，并把健康响应、资源状态和 Events 归档。

## 前置条件

- `kubernetes-cli` Agent 有 kubectl 和 curl；
- Jenkins 有 `kubeconfig-test`，只能访问测试 Namespace；
- Namespace 中存在 `sample-app-web` Deployment 和 Service；
- 如需真实邮件通知，安装 Email Extension Plugin 并配置 Jenkins SMTP；
- Script Path：`jenkins/05-enterprise-cases/40-healthcheck-notification/Jenkinsfile`。

`NOTIFY_EMAIL` 留空时仍会在 Jenkins 日志输出通知事件，不依赖邮件插件即可学习健康检查流程。

## 健康检查层次

| 层次 | 检查内容 | 失败说明 |
|---|---|---|
| 对象层 | Deployment/Service 能查询 | kubeconfig、RBAC 或对象名错误 |
| 发布层 | `rollout status` | Pod 未 Ready、镜像拉取失败、探针失败 |
| 网络层 | Service port-forward | Service selector、EndpointSlice、网络问题 |
| 应用层 | HTTP `HEALTH_PATH` 返回 2xx | 应用进程、路由、依赖或配置异常 |
| 证据层 | 状态、Events、响应归档 | 用于排障、审计和通知 |

## 通知最佳实践

成功和失败通知至少包含：

- Job 名称和构建号；
- Build URL；
- Git Commit/分支/MR 或 Tag；
- 环境和镜像 tag/digest；
- 健康检查路径和失败阶段；
- 归档证据链接；
- 责任团队和下一步动作。

通知正文不能包含 Token、密码、完整环境变量或未经脱敏的敏感日志。生产中可以把 `emailext` 替换或补充为 Teams/Slack/企业微信/工单 API，但通知凭据必须通过 Jenkins Credentials 注入。

## 故障练习

1. 使用不存在的镜像，观察 rollout 失败和 failure 通知。
2. 把 `HEALTH_PATH` 改成不存在的路径，观察 Pod Ready 但应用健康检查失败。
3. 修改 Service selector，观察 EndpointSlice 为空和 port-forward 失败。
4. 配置一个测试邮箱，比较 success 和 failure 邮件内容。
5. 把健康检查接入 Prometheus 错误率或延迟查询，讨论为什么 HTTP 200 仍可能不是深度健康。

## 思考题与参考答案

### 问题 1：为什么 rollout Ready 还不够？

参考答案：readinessProbe 只能说明 Kubernetes 认为 Pod 可以接流量；业务路由、依赖服务、权限、数据和真实用户路径仍可能失败，所以还需要 Service/HTTP 或业务冒烟检查。

### 问题 2：为什么失败通知要在 post 中发送？

参考答案：失败可能发生在任意 Stage，`post { failure }` 能统一收口，避免每个 Stage 重复写通知逻辑；但通知本身也要设置超时并避免再次阻断主故障处理。

### 问题 3：健康检查失败后是否一定回滚？

参考答案：不一定。先判断是否是应用版本、配置、依赖、流量或监控误报；可回滚的应用版本应回滚，但数据库迁移或外部副作用需要人工处置。
