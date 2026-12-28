# 08 构建参数 Parameters

## 参数的作用

Parameters 用于在构建开始前由用户或触发器传入可控输入，例如发布环境、版本号、是否执行扫描、是否部署。参数会出现在 Jenkins 构建页面，并可以通过 `params.NAME` 访问。

## 常见类型

```groovy
parameters {
    string(name: 'IMAGE_TAG', defaultValue: '', description: '镜像 Tag')
    booleanParam(name: 'RUN_SCAN', defaultValue: true, description: '执行安全扫描')
    choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '发布环境')
    text(name: 'CHANGE_NOTE', defaultValue: '', description: '变更说明')
}
```

## 参数与环境变量的区别

- `params.IMAGE_TAG`：Jenkins 参数对象，适合 Groovy 判断。
- `env.IMAGE_TAG`：Pipeline 环境变量，Shell/PowerShell 可以读取。
- 参数是用户输入，必须校验；环境变量是执行上下文，不能替代权限控制。

## 必须做输入校验

```groovy
script {
    def tag = params.IMAGE_TAG?.trim()
    if (!tag || !(tag ==~ /^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$/)) {
        error('IMAGE_TAG 格式不合法')
    }
}
```

不要直接相信用户输入。环境名、镜像 Tag、分支名、Namespace 和文件路径都应使用白名单或正则校验，防止命令注入和误发布。

## 不要把 Secret 设计成参数

密码、Token、私钥和 kubeconfig 不应使用 `string` 参数传入，因为参数可能出现在构建历史、审计记录或日志中。Secret 应放在 Jenkins Credentials 中，通过 `withCredentials` 注入。

## 练习任务

1. 增加 `DEPLOY_ENV` 和 `IMAGE_TAG` 参数。
2. 对 Tag 做正则校验，测试非法输入。
3. 用 `when { expression { ... } }` 根据参数控制部署 Stage。
4. 验证参数值是否会出现在 Jenkins 构建历史中。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#parameters
- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
