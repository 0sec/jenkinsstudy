# 16 Parallel 并行阶段

## 为什么并行

构建、单元测试、SAST、依赖扫描、镜像配置扫描之间通常没有强依赖，可以并行执行以缩短反馈时间。并行不是把所有任务无条件同时启动，而是在执行器、网络、扫描器和被测环境可承受的前提下设计。

## Declarative 写法

```groovy
stage('Quality') {
    failFast true
    parallel {
        stage('Unit Test') { steps { sh './ci/unit-test.sh' } }
        stage('SAST') { steps { sh './ci/sast.sh' } }
        stage('Dependency Scan') { steps { sh './ci/dependency-scan.sh' } }
    }
}
```

`failFast true` 表示一个并行分支失败后尽快终止其他分支。若需要所有扫描都完成并统一生成报告，可以不启用 fail-fast，但要在结束时汇总结果。

## 并行设计要点

- 互不修改同一文件，或为每个分支准备独立工作区/目录。
- 不要让多个分支同时操作同一个测试数据库或 Namespace。
- 通过不同 `agent` 将安全扫描和业务构建隔离。
- 对昂贵扫描设置 Stage timeout，防止并行任务长期占用资源。
- 并行结果要统一归档，避免某一个分支日志不可见。

## 常见问题

- 共享工作区产生竞争，导致测试随机失败。
- 并行数量过大，Jenkins Agent、CPU、网络和许可证耗尽。
- 某分支失败后仍继续部署，因为没有明确汇总失败状态。
- 在 parallel 分支中使用不适合并发的 `milestone` 或共享状态。

## 练习任务

把单元测试、Trivy、SAST 做成三个并行分支，分别设置标签和超时，比较串行与并行构建时长。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#parallel
- https://www.jenkins.io/doc/book/pipeline/syntax/#failfast
