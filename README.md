# 场景 04：安全门禁——Trivy 文件和 Kubernetes 配置扫描

## 学习目标

这一关把安全检查单独拿出来，理解它不是“最后顺手跑一下的命令”，而是可以阻断发布的质量门禁：

- 扫描应用构建上下文中的漏洞、错误配置和疑似 Secret；
- 扫描 Kubernetes Deployment/Service 配置；
- 同时保存扫描结果，即使门禁失败也能查看报告；
- 区分扫描器执行失败和确实发现高危问题。

## 前置条件

- Jenkins Agent 存在 `/opt/trivy/trivy`；
- Script Path 设置为 `jenkins/07-capstone/52-learning-lab-scenarios/56-security-gate/Jenkinsfile`；
- 只需要 Git checkout 和 Trivy，不需要 Docker、Harbor 或 Kubernetes 凭据。

## 执行流程

```text
Checkout
   ↓
Preflight：确认 Trivy
   ↓
Trivy fs：应用目录
   ↓
Trivy config：Kubernetes 目录
   ↓
任一 HIGH/CRITICAL → 阻断流水线
   ↓
Post：归档两个扫描报告
```

## 教师讲解：为什么使用 `set +e`

如果直接在 `set -e` 下执行第一条 Trivy 命令，文件系统扫描一旦发现问题，Shell 会立即退出，Kubernetes 配置扫描就不会执行，报告也可能不完整。

本 Jenkinsfile 暂时关闭 `set -e`，分别保存两个退出码，再统一判断门禁结果。这样一次构建可以看到两类风险；这不等于忽略风险，最后仍然会以非零退出码阻断流水线。

## 故障练习

1. 在测试分支的应用目录中加入一个不应提交的假 Secret，观察 Trivy secret 扫描结果。不要使用真实凭据。
2. 临时删除 Deployment 的安全上下文，观察配置扫描是否给出建议。
3. 将 `TRIVY_BIN` 改成不存在的路径，区分 Preflight 环境失败和扫描发现失败。
4. 先把报告归档后再查看 Jenkins 的构建状态，理解“失败构建也需要证据”。

## 思考题与参考答案

### 问题 1：为什么文件系统扫描不能替代镜像扫描？

参考答案：文件系统扫描关注源码和构建上下文，镜像扫描还会看到基础镜像层、系统包和最终镜像内容，两者覆盖范围不同。

### 问题 2：发现 HIGH 是否一定代表不能发布？

参考答案：技术上取决于团队门禁策略；本教学示例把 HIGH/CRITICAL 都设置为阻断，生产环境应结合可利用性、暴露面、修复期限和风险接受流程定义例外。

### 问题 3：为什么安全门禁应该在镜像 push 前？

参考答案：尽早阻断可以减少不合规制品进入仓库。实际项目还可以在 push 后增加镜像层扫描，形成源码、配置和制品多层检查。

## 清理

扫描报告只作为 Jenkins 构建归档。按项目的构建保留策略清理旧报告；不要把报告中的测试值或疑似 Secret 复制到公开文档中。
