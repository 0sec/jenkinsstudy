# 37 Jenkinsfile 校验与 Pipeline 测试

## 为什么要校验

Jenkinsfile 是可执行代码。语法错误、插件 Step 不存在、参数写错、Secret 插值和条件逻辑错误都可能在真正构建时才暴露。应把校验前移到提交前、合并前和隔离 Jenkins 集成测试。

## 校验层次

1. 编辑器语法高亮和基础 Groovy 检查。
2. `jenkins-lint` 离线检查 Declarative 结构和常见安全问题。
3. Jenkins Declarative Linter 检查实际控制器支持的语法。
4. Pipeline Unit 对 Shared Library 和关键逻辑做单元测试。
5. 隔离 Jenkins 环境验证插件、Agent、凭据、SCM 和外部平台集成。

## 官方 Linter

```bash
# SSH CLI
ssh -p "$JENKINS_PORT" "$JENKINS_HOST" declarative-linter < Jenkinsfile

# HTTP API
curl --user "$JENKINS_USER:$JENKINS_TOKEN" \
  -F "jenkinsfile=<Jenkinsfile" \
  "$JENKINS_URL/pipeline-model-converter/validate"
```

只使用最小权限的 Linter 账号，不把 Token 写进脚本或仓库；HTTPS 证书必须正常校验。

## 测试重点

- 参数为空、非法 Tag、错误分支和错误环境。
- 依赖下载失败、扫描器不可用、Harbor 超时和 Kubernetes rollout 失败。
- 凭据缺失、权限不足、审批拒绝和人工中止。
- 安全门禁阻断、风险接受、报告归档和回滚。
- Shared Library 升级后的兼容性和回滚。

## 练习任务

先对本目录 Jenkinsfile 做本地检查，再开启 `RUN_REMOTE_LINT` 调用 Jenkins；为 Shared Library 增加一个成功和一个失败测试，最后在隔离 Jenkins 中验证真实插件 Step。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/development/
- https://www.jenkins.io/doc/pipeline/steps/pipeline-model-definition/
- https://www.jenkins.io/doc/pipeline/steps/
