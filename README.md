# 41 安全案例：Secret、SCA、SAST、IaC 综合门禁

## 为什么要拆成多个门禁

安全风险不是一个扫描器能覆盖的：

```text
Secret/Token 泄露  →  凭据立即轮换
SCA              →  第三方依赖和 CVE
SAST             →  源代码安全缺陷
IaC              →  Kubernetes/基础设施错误配置
```

本案例使用 Declarative Pipeline 的 `parallel` 同时执行四类检查，任一门禁失败，流水线整体失败；即使某类失败，其他报告也尽量生成并归档。

## 前置条件

`security-scanner` Agent 需要：

- `/opt/gitleaks/gitleaks`；
- `/opt/trivy/trivy` 及更新的漏洞数据库；
- `/opt/semgrep/semgrep` 和受控 Java 规则目录；
- Maven、kubectl；
- Script Path：`jenkins/05-enterprise-cases/45-security-composite-gate/Jenkinsfile`。

## 四类门禁对比

| 门禁 | 检查对象 | 典型发现 | 失败处理 |
|---|---|---|---|
| Secret | 工作区、Git 历史、配置 | Token、密码、私钥 | 立即阻断并轮换 |
| SCA | 直接/传递依赖 | CVE、过期组件 | 升级、替换或限时风险接受 |
| SAST | 源代码 | 注入、SSRF、越权模式 | 修复代码或限时例外 |
| IaC | Docker/K8s/Terraform 等配置 | privileged、latest、缺少限制 | 修清单或更新策略例外 |

## 企业门禁分层

### MR 阶段

运行快速 Secret、SAST 和依赖检查，不访问生产凭据。报告回写 MR，减少合并后才发现问题。

### 主干阶段

运行完整 SCA、SAST、IaC、镜像扫描和 SBOM 生成。高危问题阻断制品发布。

### Release 阶段

验证制品 digest、SBOM、签名、漏洞豁免期限和审批证据。不能只因为主干构建成功就自动认为可以发布生产。

### 集群阶段

使用 Kyverno/OPA/Gatekeeper 和镜像签名准入再次校验。Jenkins 扫描不能替代集群 Admission。

## 故障练习

1. 仅制造假 Secret，观察 Secret Gate 失败但其他报告是否仍生成。
2. 引入旧版 Maven 依赖，观察 SCA 失败。
3. 加入危险 Java 代码，观察 SAST 失败。
4. 在 Deployment 中启用 privileged，观察 IaC 失败。
5. 设计一个有责任人和到期时间的风险接受记录，验证只对单条规则生效，不关闭整个扫描器。

## 常见误区

- 把所有扫描串行放在最后，反馈慢且报告不完整；
- 只扫描源码不扫描最终镜像和 IaC；
- 发现 Secret 后只删文件、不轮换凭据；
- 用 `--exit-code 0` 永久关闭门禁；
- 把扫描报告归档到公开位置，导致报告本身泄露信息；
- 允许不可信 MR 使用生产凭据或 Docker Socket；
- 没有漏洞例外到期时间，导致临时例外永久化。

## 思考题与参考答案

### 问题 1：为什么 Secret 扫描失败应优先于一般漏洞修复？

参考答案：Secret 可能立即被利用，影响通常不止当前代码；必须先吊销/轮换并评估访问日志，再处理代码和历史清理。

### 问题 2：四类扫描都通过是否一定安全？

参考答案：不一定。扫描存在漏报，业务逻辑、运行时配置、权限模型、供应链完整性和真实流量仍需测试、评审、准入和监控。
