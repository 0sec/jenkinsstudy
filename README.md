# 05 Stages、Stage 与 Steps

## 三个概念

- `stages`：Pipeline 的阶段集合，例如 Checkout、Build、Test、Scan、Deploy。
- `stage`：一个可视化、可统计、可重启的业务阶段。
- `steps`：阶段内实际调用的 Jenkins Step，例如 `sh`、`bat`、`checkout`、`junit`、`archiveArtifacts`、`withCredentials`。

## 常用 Steps

```groovy
steps {
    checkout scm
    sh './ci/build.sh'
    junit testResults: '**/target/surefire-reports/*.xml', allowEmptyResults: true
    archiveArtifacts artifacts: '**/target/*.jar', fingerprint: true
}
```

Jenkins Step 的来源可能是 Jenkins 核心、Pipeline 插件或其他插件。遇到“不认识某个 Step”时，先到 Jenkins 的 Pipeline Syntax/Snippet Generator 和 Pipeline Steps Reference 查询，而不是直接猜参数。

## Shell 执行结果

`sh`/`bat` 默认返回非零退出码时会让 Stage 失败。需要自行判断时使用 `returnStatus: true`；需要拿输出时使用 `returnStdout: true`，并及时 `.trim()`。

```groovy
def status = sh(returnStatus: true, script: './ci/check.sh')
if (status != 0) { unstable('检查未通过') }
```

## Stage 设计建议

- Stage 名称要让发布人员看懂，不要只写工具名称。
- 测试报告、扫描报告和制品归档放在对应阶段的 `post` 中。
- 不要把几十个无关命令拆成几十个 Stage，避免增加日志和 CPS 开销。
- 对可能失败但不阻断的检查使用 `catchError` 或 `warnError`，明确记录最终状态。

## 练习任务

1. 在本目录增加 Checkout、Build、Test 三个 Stage。
2. 让测试命令返回非零，观察默认失败行为。
3. 改为 `catchError(buildResult: 'UNSTABLE')`，比较 Failure 和 Unstable 的差异。
4. 用 Pipeline Syntax Generator 生成 `junit` 和 `archiveArtifacts` 代码。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/
- https://www.jenkins.io/doc/pipeline/steps/
- https://www.jenkins.io/doc/pipeline/steps/workflow-basic-steps/
