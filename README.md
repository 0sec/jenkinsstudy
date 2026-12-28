# 25 企业案例：Docker + Harbor

## 业务目标

将应用构建为容器镜像，执行镜像安全扫描，使用 Harbor robot 账号推送到指定项目，获取不可变 digest，并为 Kubernetes/GitOps 发布提供唯一镜像引用。

## 标准流程

```text
Checkout
  -> Dockerfile/构建上下文校验
  -> docker build
  -> Trivy image scan
  -> Harbor robot login
  -> docker push
  -> Registry API 获取 sha256 digest
  -> 生成 image-reference
```

## Tag 策略

推荐：`应用名:BUILD_NUMBER-COMMIT_SHA`。Tag 只用于定位，人为可读；生产清单应使用：

```text
harbor.example/project/app@sha256:<digest>
```

禁止使用 `latest` 作为生产发布输入，因为它可以被覆盖，无法准确回滚和审计。

## Harbor 权限

- 使用项目级 robot 账号，不使用 Harbor 管理员账号。
- CI 账号只授予目标项目 push/pull 权限。
- 生产项目限制删除和覆盖 Tag。
- Jenkins Agent 配置 Harbor 私有 CA，不要使用 `--insecure` 绕过 TLS。
- 推送后读取 Registry API 返回的 `Docker-Content-Digest`，并校验必须是 `sha256:` 开头。

## 安全门禁

扫描必须设置明确严重性和退出码，例如 HIGH/CRITICAL 命中时返回非零；报告要归档并推送漏洞管理平台。误报、风险接受和例外不能通过永久添加 `|| true` 解决。

## 运行前配置

- Agent 标签：`linux-docker`。
- 工具：Docker CLI、Trivy、curl、Git。
- 凭据：`harbor-robot`。
- Harbor 地址、项目名、CA 路径替换为实际环境。
- 确认 Agent 是否允许使用 Docker Socket；生产更推荐 Kaniko/BuildKit 等隔离构建方式。

## 常见问题

- Docker 登录失败：检查 CA、DNS、凭据和 Harbor 项目权限。
- 构建上下文错误：确认 Dockerfile 中 `COPY` 的文件在上下文目录内。
- 扫描器无法拉取基础镜像：配置镜像代理或 Harbor pull-through cache。
- Tag 推送成功但 digest 获取失败：检查 Accept Header、Harbor API 和反向代理。

## 练习任务

先构建并扫描本地镜像，再推送到测试项目；修改镜像内容后重新推送，比较两个 digest 并验证生产清单不能只使用 Tag。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/docker/
- https://www.jenkins.io/doc/pipeline/steps/docker-workflow/
