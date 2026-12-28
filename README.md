# 07 Git Checkout 与源码获取

## Checkout 的作用

Jenkins 只有把源码拉到 Agent 工作区后，才能执行编译、测试、扫描和打包。Declarative Pipeline 默认可能自动 checkout；显式使用 `skipDefaultCheckout(true)` 后，再通过 `checkout scm` 控制源码获取时机。

## 两种常见写法

```groovy
checkout scm
```

适合 Pipeline 已经由 SCM Job 配置好仓库和分支的场景。

```groovy
git branch: 'main',
    credentialsId: 'gitlab-https',
    url: 'https://gitlab.example.com/team/app.git'
```

适合需要在 Pipeline 中明确指定仓库、分支或多仓库 checkout 的场景。

## 企业级 Checkout 检查

```bash
git rev-parse --verify HEAD
git rev-parse --short=12 HEAD
git status --short
```

应把 Commit SHA、分支、触发人和构建号写入构建描述或制品元数据，保证镜像和发布结果可追溯。

## 性能与完整性

- 大仓库可以使用浅克隆，但需要确认版本追溯和变更分析不会受影响。
- 子模块、Git LFS、稀疏检出要显式配置并测试凭据传递。
- 多仓库构建要分别校验 Commit SHA，不能只记录主仓库版本。
- 在复用工作区前执行 `deleteDir()` 或 `cleanWs()`，防止旧文件污染构建。
- PR 构建要确认检出的是合并结果、源分支还是目标分支。

## 安全注意事项

不要把 Token 拼进仓库 URL 并写入日志；使用 Jenkins Credentials 和 Git 插件。对来自不可信 PR 的代码，不能把有权推送生产仓库的凭据暴露给它。

## 练习任务

1. 使用 `checkout scm` 拉取当前仓库。
2. 输出 Commit SHA 并写入 `build-info.txt`。
3. 模拟工作区残留，比较 `deleteDir()` 前后的结果。
4. 配置 GitLab Webhook，验证提交是否触发构建。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- https://www.jenkins.io/doc/pipeline/steps/
