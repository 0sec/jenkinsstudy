# 31 多分支、PR 与 Webhook

## 官方模型

Multibranch Pipeline 会扫描一个代码仓库，为包含 Jenkinsfile 的分支和 Pull Request 自动创建子任务。这样不需要为 `main`、`dev`、feature 分支手工复制 Job；分支的流水线定义由仓库中的 Jenkinsfile 统一管理。

## 典型架构

```text
GitLab Push/Merge Request Webhook
        -> Jenkins Branch Source
        -> 分支索引/PR 发现
        -> 每个分支独立构建
        -> PR 门禁
        -> 合并到主干后发布
```

## 常用环境变量

| 变量 | 含义 |
|---|---|
| `BRANCH_NAME` | 当前分支或变更分支 |
| `CHANGE_ID` | PR/MR 编号，普通分支为空 |
| `CHANGE_TARGET` | PR 目标分支 |
| `TAG_NAME` | Tag 构建的 Tag 名 |
| `BUILD_NUMBER` | Jenkins 构建编号 |

## 分支策略

- PR：Checkout、编译、单元测试、SAST/SCA、Secret Scan；禁止生产部署。
- `dev`：允许自动部署测试环境。
- `main`：执行完整门禁，发布测试或等待生产审批。
- `release-*`/Tag：生成候选版本，镜像使用不可变 Tag/Digest。

## Webhook 与定期索引

Webhook 可以快速触发构建，但网络故障、权限变化或事件丢失会造成漏构建。企业环境应配置 Webhook，并保留定期分支索引作为兜底；同时限制扫描频率，避免大量无效构建。

## 安全注意事项

不可信 PR 可能修改 Jenkinsfile。不要让所有 PR 直接访问生产凭据、Docker Socket 或 Kubernetes API；受信任库、生产发布和密钥要放在受控 Job/Folder 边界内。

## 练习任务

创建一个 Multibranch Pipeline，配置 GitLab 分支发现和 MR Webhook，分别提交 feature、MR 和 main 分支，观察 `when { changeRequest() }` 与 `branch` 的执行差异。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/multibranch/
- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
