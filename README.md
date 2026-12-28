# 19 Docker 镜像与 Harbor

## 标准流程

```text
Checkout -> Dockerfile 检查 -> docker build -> 镜像扫描
         -> Harbor 登录 -> push -> 获取 digest -> 发布/GitOps
```

## Docker Pipeline 与 CLI

Jenkins 可以通过 Docker Pipeline 插件使用 `docker` Agent 或 `docker.image(...).inside`，也可以在预装 Docker CLI 的 Agent 中直接执行 `docker build/push`。企业环境应统一选择一种方式，避免不同 Job 依赖不一致。

## 登录与推送

```groovy
withCredentials([usernamePassword(credentialsId: 'harbor-robot',
    usernameVariable: 'HARBOR_USER', passwordVariable: 'HARBOR_PASSWORD')]) {
    sh '''
        set -eu
        printf '%s' "$HARBOR_PASSWORD" | docker login harbor.example \
            --username "$HARBOR_USER" --password-stdin
        docker push "$IMAGE_REF"
    '''
}
```

不要在命令行参数、Jenkinsfile 或日志中暴露密码。Harbor 使用项目级 robot 账号，按 push/pull、仓库和环境区分权限。

## Tag 与 Digest

Tag 便于人阅读，但可能被覆盖；digest 是不可变引用。推荐使用 `BUILD_NUMBER-CommitSHA` 生成 Tag，push 后通过 Registry API 获取 `sha256:...`，部署清单写入 digest，而不是 `latest`。

## Harbor 企业控制

- 配置私有 CA 并让 Jenkins Agent 信任该 CA。
- 开启镜像漏洞扫描和签名/验证策略。
- 对生产项目限制删除、覆盖和匿名访问。
- 记录镜像来源、构建号、Commit、扫描结果和审批记录。
- 不让构建容器无条件挂载宿主机 Docker Socket。

## 练习任务

构建一个示例镜像，使用 robot 账号 push 到测试项目，扫描 HIGH/CRITICAL，查询 digest，并把 digest 写入一个 Kubernetes Deployment 文件。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/docker/
- https://www.jenkins.io/doc/pipeline/steps/docker-workflow/
