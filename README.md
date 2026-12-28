# 17 Matrix 多维构建

## 适用场景

Matrix 用于对多个维度组合执行同一套 Stage，例如 JDK 版本 × 操作系统、Python 版本 × 数据库版本、架构 × 构建模式。它适合验证兼容性，不适合把所有环境都当成发布环境。

## 基本结构

```groovy
stage('Compatibility Test') {
    matrix {
        axes {
            axis {
                name 'JDK'
                values '17', '21'
            }
            axis {
                name 'OS'
                values 'linux', 'windows'
            }
        }
        stages {
            stage('Test') {
                steps { echo "JDK=${JDK}, OS=${OS}" }
            }
        }
    }
}
```

上例产生 2×2=4 个组合。每个组合拥有自己的环境变量和执行上下文。

## 组合控制

可以使用 `excludes` 排除不支持的组合，例如某个 JDK 不支持 Windows；也可以给 Matrix 配置 `when`，只在特定分支或参数下运行。

## 企业注意事项

- 先计算组合数量和最大并发，防止资源爆炸。
- 兼容性测试应使用隔离 Agent 和独立测试数据。
- 只在主干、夜间任务或发布候选版本运行全矩阵，PR 可以运行最小矩阵。
- 失败策略要明确：一个组合失败是否阻断整体发布。
- 记录每个组合的工具版本和结果，不要只保存总体 SUCCESS/FAILURE。

## 练习任务

将 JDK 17/21 和 Linux/Windows 组合起来，增加一个不支持的组合排除规则，再为 PR 和主干设置不同矩阵范围。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#matrix
- https://www.jenkins.io/doc/book/pipeline/syntax/#axes
