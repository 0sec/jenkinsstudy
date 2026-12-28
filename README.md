# 场景 01：基础 CI——构建、测试和报告

## 学习目标

这一关只做持续集成，不构建镜像、不访问 Harbor、不连接 Kubernetes。完成后应能解释：

- Jenkins 如何从 SCM checkout 源码；
- `mvn clean verify` 为什么同时包含编译和测试；
- JUnit XML 如何显示在 Jenkins 测试报告中；
- 为什么构建产物要归档并保留 fingerprint。

## 前置条件

- Jenkins Agent 安装 JDK 17 和 Maven；
- Pipeline、Git、JUnit 相关插件可用；
- 将任务的 Script Path 设置为 `jenkins/07-capstone/52-learning-lab-scenarios/53-basic-ci/Jenkinsfile`；
- SCM checkout 的仓库根目录中存在 `devsecops-pipeline/java-app`。

本场景不需要 Harbor 凭据、不需要 Docker、不需要 kubeconfig，适合第一堂课使用。

## 执行流程

```text
Checkout
   ↓
Preflight：检查 JDK、Maven 和 pom.xml
   ↓
Build and Test：mvn clean verify
   ↓
Post：发布 JUnit 报告，归档 JAR
```

运行后在 Jenkins 中查看：

1. `Build and Test` 控制台，确认测试数量和结果；
2. 测试报告页面，确认 JUnit 报告被识别；
3. 构建的 Artifacts，确认 JAR 已归档；
4. 构建描述中是否能追溯到对应构建。

## 教师讲解

### 为什么显式 checkout

`skipDefaultCheckout(true)` 关闭默认 checkout，`checkout scm` 明确表达“源码来自任务配置的 SCM”。教学阶段这样更容易观察工作区；实际项目也可以使用 Jenkins 默认 checkout。

### 为什么测试报告放在 `post { always }`

测试失败时也要收集报告。若把 `junit` 只放在正常步骤中，失败构建往往只剩一段错误日志，学习者无法从报告查看失败用例。

### 为什么归档 JAR

归档是 Jenkins 构建记录中的结果快照，适合教学和短期追溯。生产环境通常还会把 JAR 推送到 Nexus、Harbor 或其他制品库；不要把 Jenkins 构建目录当成长期制品仓库。

## 故障练习

1. 暂时把 `HelloController` 的返回值改错，观察测试失败时 JUnit 报告是否仍然生成。
2. 把 `mvn` 从 Agent 的 PATH 中移除，观察 `Preflight` 如何区分“环境问题”和“代码测试失败”。
3. 删除 `target/surefire-reports` 后重新运行，理解 `allowEmptyResults: false` 为什么会让报告缺失成为问题。

## 思考题与参考答案

### 问题 1：Checkout 失败时为什么没有测试报告？

参考答案：源码尚未进入工作区，Maven 没有执行，也就不会产生 JUnit XML。此时应该检查 SCM 地址、分支和凭据，而不是排查测试代码。

### 问题 2：测试通过是否等于应用可以部署？

参考答案：不等于。测试只覆盖已编写的行为；镜像构建、配置、权限、网络、资源和 Kubernetes 探针仍可能失败。

### 问题 3：为什么这个场景不直接构建 Docker 镜像？

参考答案：教学上先分离 CI 和制品发布两个概念。先证明源码质量门禁工作，再在场景 02 引入容器工具和 Harbor 权限，故障范围更小。

## 清理

本场景只产生 Jenkins 构建记录和归档物。删除旧构建记录时遵循 Jenkins 的保留策略，不需要删除 Kubernetes 资源。
