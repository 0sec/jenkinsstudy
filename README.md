# 02 Declarative Pipeline 与 Scripted Pipeline

## 核心区别

Jenkins 支持两种 Pipeline 语法。Declarative 更结构化、更适合团队统一规范；Scripted 以 Groovy 为基础，灵活性更高，但更容易把流程写成难以审计的程序。

| 对比项 | Declarative | Scripted |
|---|---|---|
| 外层结构 | 必须是 `pipeline {}` | 通常从 `node {}` 开始 |
| 约束 | 强，语法错误更容易提前发现 | 弱，几乎可以写任意 Groovy |
| 可读性 | 适合标准 CI/CD | 适合复杂动态流程 |
| 门禁能力 | `when`、`post`、`matrix`、`input` 更直观 | 需要自己编排 |
| 推荐场景 | 企业公共模板、业务流水线 | 少量复杂动态流程或遗留项目 |

## Declarative 示例

```groovy
pipeline {
    agent any
    stages {
        stage('Build') {
            steps { sh 'make build' }
        }
    }
}
```

## Scripted 示例

```groovy
node('linux') {
    stage('Build') {
        sh 'make build'
    }
}
```

## `script` 的正确定位

Declarative 中可以使用 `script {}` 临时进入 Groovy 脚本模式，但它应该只承担少量动态判断、参数计算或循环。不要把整个 Pipeline 都包在 `script` 中，否则会失去 Declarative 的结构校验、可视化和标准门禁能力。

## 企业选择建议

- 新项目优先 Declarative。
- 跨项目逻辑放到 Shared Library，而不是在每个 Jenkinsfile 中复制 Scripted 代码。
- 复杂逻辑尽量放在版本化的 Shell/Python/PowerShell 脚本中。
- 对不可信分支和 PR，禁止调用拥有生产权限的受信任脚本。

## 练习任务

1. 分别运行本目录的 Declarative 和 Scripted 示例。
2. 在 Declarative 中加入 `script {}` 计算镜像 Tag。
3. 把动态逻辑移到 `vars/` Shared Library，比较维护成本。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/
- https://www.jenkins.io/doc/book/pipeline/shared-libraries/
