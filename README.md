# 35 Jenkins 安全治理与凭据权限

## 两层访问控制

Jenkins 安全由 Security Realm 和 Authorization Strategy 两部分组成：前者决定用户如何认证、属于哪些组；后者决定用户可以访问哪些 Job、Folder、凭据、节点和管理功能。两者必须同时配置，不能只依赖登录认证。

## 凭据最小权限

凭据优先定义在最低必要范围。Controller 全局凭据可以被更多 Pipeline 看到，Folder 凭据通常更容易按团队隔离。每个系统使用独立账号和独立权限：GitLab 只读 checkout、Harbor robot push、Kubernetes ServiceAccount 只访问目标 Namespace。

## 不可信代码边界

PR 中的 Jenkinsfile 也是可执行代码。不要让不可信 PR 直接使用生产凭据、Docker Socket、主机文件系统或 cluster-admin。生产部署应由受信任的主分支 Job、受控 Shared Library 和审批流程完成。

## Groovy Sandbox 与 Script Approval

Groovy Sandbox 用于限制 Pipeline 访问危险 API；Script Approval 允许管理员批准特定方法。批准前必须确认调用来源、影响和替代方案，不能为了消除构建错误而批量批准未知方法或关闭安全机制。

## 凭据防泄露

- 不在 Groovy 双引号中插入 Secret。
- Shell 中关闭命令回显，不主动 `echo` Secret。
- 不把 Secret 写入 artifacts、缓存、镜像和 Git。
- 构建完成清理 Secret File 和临时目录。
- 使用短期 Token、轮换、审计和到期时间。

## 练习任务

创建 Folder 级 Harbor 凭据和测试 kubeconfig，给一个 Job 授权但不给另一个 Job 授权；用不可信分支验证其无法访问生产凭据。

## 官方资料

- https://www.jenkins.io/doc/book/system-administration/security/
- https://www.jenkins.io/doc/book/security/credentials/
- https://www.jenkins.io/doc/book/managing/script-approval/
