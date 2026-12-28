# 30 多环境发布与生产审批企业案例

## 目标

建立从开发、测试到生产的晋级流程：同一份已验证制品逐级发布，生产操作需要人工审批、变更记录和可验证回滚，而不是每个环境重新构建一份镜像。

## 推荐模型

```text
Build once
  -> Scan once
  -> dev 自动发布
  -> test 集成/冒烟测试
  -> 变更评审和人工审批
  -> prod 发布
  -> 健康检查和监控确认
```

| 环境 | 触发 | 控制 |
|---|---|---|
| dev | 提交后自动 | 快速验证、基础扫描 |
| test | 主干或手动 | 集成测试、冒烟、数据检查 |
| prod | 人工审批 | 变更窗口、双人复核、回滚方案 |

## 制品晋级

`IMAGE_REF` 应是同一个不可变 digest，环境配置通过 ConfigMap、Secret、Helm values 或 GitOps overlay 区分。不要在 prod 阶段重新执行不一致的构建，也不要允许用户随意输入未扫描的镜像地址。

## 审批内容

审批人应能看到：应用和环境、Commit、镜像 digest、漏洞门禁、测试结果、变更单、发布窗口、影响范围、监控指标和回滚命令。`input` 的 `submitter` 只能限制审批组，真正权限还需要 Jenkins RBAC 和生产凭据隔离。

## 回滚策略

- 直接 Kubernetes 发布：`kubectl rollout undo`，随后检查 Ready 和业务健康。
- GitOps 发布：恢复上一 Git Commit 或镜像 digest，等待 Argo CD 同步。
- 数据库变更：提前设计向后兼容和反向迁移，不要只准备应用回滚。
- 回滚结束后输出事件、日志、影响范围和复盘改进项。

## 练习任务

分别发布 dev/test/prod，验证 prod 不能跳过审批；使用错误镜像触发 rollout 失败，保存事件并回滚到上一 digest，最后补充发布审计记录。

## 关联文件

- `Jenkinsfile`
- `../../04-cicd-capabilities/23-enterprise-pipeline/`
- `../30-kubernetes-direct-deploy/`
- `../32-gitops-argocd/`

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#input
- https://www.jenkins.io/doc/book/pipeline/running-pipelines/
