# 06 Windows Jenkinsfile

## 为什么需要单独学习

Windows Agent 的命令解释器、路径、权限、凭据注入和进程管理方式与 Linux 不同。Jenkinsfile 仍然是同一套 Pipeline DSL，但执行命令通常使用 `bat` 或 `powershell`。

## 基本写法

```groovy
pipeline {
    agent { label 'windows' }
    stages {
        stage('Check') {
            steps {
                bat 'java -version'
                powershell '$PSVersionTable.PSVersion'
            }
        }
    }
}
```

## `bat` 与 `powershell`

| Step | 特点 | 适用场景 |
|---|---|---|
| `bat` | 调用 `cmd.exe`，兼容传统批处理 | Maven、MSBuild、老项目脚本 |
| `powershell` | PowerShell 语法和对象管道 | Windows 管理、JSON、文件和网络操作 |
| `pwsh` | PowerShell 7 | 跨平台 PowerShell |

## Windows Agent 注意事项

- Jenkins 服务账号的 PATH、JAVA_HOME 和用户桌面环境可能不同。
- 统一使用 `WORKSPACE`、`BUILD_NUMBER` 等 Jenkins 环境变量，不要写死用户目录。
- 路径优先使用 `Join-Path`，避免混用 `/` 和 `\`。
- 构建前确认 Java、Git、Maven、Docker、扫描器的版本。
- 不要用管理员账号运行所有构建；需要特权时单独配置标签和服务账号。

## 错误处理

PowerShell 脚本建议设置 `$ErrorActionPreference = 'Stop'`，并明确返回非零退出码；否则某些非终止错误可能不会让 Jenkins Stage 失败。

## 练习任务

1. 用 `bat` 和 `powershell` 分别输出 Java 版本。
2. 读取 `BUILD_NUMBER` 并生成一个构建目录。
3. 让 PowerShell 命令失败，观察 Jenkins 对退出码的处理。
4. 使用 `withCredentials` 注入凭据后验证日志中没有明文。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/
- https://www.jenkins.io/doc/pipeline/steps/workflow-durable-task-step/
