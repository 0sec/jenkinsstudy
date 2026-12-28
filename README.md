# 28 GitOps 与 Argo CD 发布企业案例

## 架构目标

Jenkins 负责 CI：构建、测试、扫描、推送镜像、生成不可变 digest 并更新 GitOps 仓库；Argo CD 负责 CD：监听 GitOps 仓库、同步 Kubernetes、报告 Health/Sync 状态。Jenkins 不直接持有生产集群管理员权限。

## 推荐流程

```text
源码提交
  -> Jenkins 构建/扫描
  -> Harbor 推送
  -> 获取 sha256 digest
  -> 更新 GitOps Deployment
  -> Git 评审/合并
  -> Argo CD 同步
  -> Kubernetes rollout/health
```

## Jenkins 只修改受控内容

流水线只应更新目标 Deployment 的镜像字段、版本或受控参数，不要直接重写整份生产清单。更新前执行 YAML/Kustomize 渲染验证，更新后检查 Git diff，避免误改 Namespace、Service、RBAC 或 NetworkPolicy。

## 不可变发布

Tag 用于人阅读，digest 用于实际部署：

```text
harbor.example/devsecops/learning-web@sha256:<digest>
```

同一 digest 在 dev、test、prod 晋级，不能每个环境重新构建一次，否则无法证明测试的正是生产运行的制品。

## 安全与审计

- GitOps 仓库开启分支保护、代码评审和提交签名/审计策略。
- Jenkins 使用 GitLab 最小权限 Token，只能推送指定分支或创建 Merge Request。
- Argo CD 使用最小权限 ServiceAccount，并限制可管理的 Project/Namespace。
- 生产发布记录 Git Commit、镜像 digest、审批人、同步时间和健康结果。

## 失败与回滚

Argo CD 同步失败时保留应用事件、Pod 日志、Health 状态和 Git Commit；回滚可以恢复上一 Git 提交或上一镜像 digest。回滚后仍要执行 rollout 和业务健康检查。

## 练习任务

先使用 `PUSH_GITOPS=false` 验证构建和 digest，再在测试分支更新 Deployment 镜像字段，观察 Argo CD 同步和回滚；最后模拟非法 YAML，验证 Jenkins 在提交前阻断。

## 关联文件

- `Jenkinsfile`
- `../../07-capstone/52-learning-lab-scenarios/57-gitops-argocd/`
- `../../../DEVSECOPS-FULL-RUNBOOK.md`
- `../../../k8s/learning-lab/11-devops/argocd/`

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- https://www.jenkins.io/doc/book/pipeline/shared-libraries/
