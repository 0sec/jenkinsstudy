# 10 Credentials 凭据管理

## 凭据的正确模型

凭据应存储在 Jenkins Credentials 中，Jenkinsfile 只引用 `credentialsId`。常见类型包括 Secret Text、Username with password、SSH Username with private key、Secret File 和证书。

## 推荐写法

```groovy
withCredentials([usernamePassword(
    credentialsId: 'harbor-robot',
    usernameVariable: 'HARBOR_USER',
    passwordVariable: 'HARBOR_PASSWORD'
)]) {
    sh '''
        set +x
        printf '%s' "$HARBOR_PASSWORD" | docker login harbor.example \
            --username "$HARBOR_USER" --password-stdin
    '''
}
```

凭据在闭包范围内临时注入，使用后应尽快离开作用域。Jenkins 会尝试遮蔽日志中的 Secret，但遮蔽不是绝对防泄露机制，脚本不能主动打印、写入制品或上传日志。

## 凭据范围

优先使用 Folder/Job 级凭据，只有确实需要全局复用时才放到 Controller 全局凭据域。凭据权限应与 Job、Folder、用户组和 Agent 权限一起设计。

## 高风险错误

- 把密码写进 Jenkinsfile、Shell、Dockerfile、镜像标签或 Git URL。
- 使用 Groovy 双引号插入 Secret：`sh "curl -u ${PASSWORD} ..."`。
- 在 `set -x` 或 PowerShell 命令回显中暴露凭据。
- 让不可信 PR 使用生产凭据。
- 把 Secret File 放在公共工作区并在构建结束后不清理。
- 以管理员 Token 访问 GitLab、Harbor 或 Kubernetes。

## 企业落地

GitLab、Harbor、DefectDojo、云平台和 Kubernetes 分别使用独立凭据；每个凭据配置过期、轮换、责任人、用途和审计记录。生产凭据最好由外部 Secret Manager 或短期 Token 提供。

## 练习任务

1. 创建一个 Secret Text，使用 `withCredentials` 读取但不打印。
2. 创建 Harbor robot 账号，只授予项目级 push 权限。
3. 检查构建日志、归档制品和工作区，确认没有 Secret。
4. 轮换凭据，验证流水线不需要修改 Jenkinsfile。

## 官方资料

- https://www.jenkins.io/doc/book/security/credentials/
- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/#handling-credentials
- https://www.jenkins.io/doc/pipeline/steps/credentials-binding/
