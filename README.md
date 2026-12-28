# 27 安全门禁企业案例

## 业务目标

把安全检查接入研发交付流程，在可接受的时间内发现源码、依赖、密钥、Dockerfile、Kubernetes 配置和镜像风险，并根据风险策略决定通过、告警、阻断或进入风险接受。

## 门禁流程

```text
Checkout
  -> SAST/SCA/Secret Scan
  -> IaC/Kubernetes 配置扫描
  -> 镜像构建和镜像扫描
  -> 结果归档
  -> DefectDojo/Jira 入库
  -> 按策略阻断或放行
```

## 严重性不能单独决定门禁

建议至少考虑：严重性、可利用性、是否进入 CISA KEV、互联网暴露面、业务重要性、运行时可达性、修复 SLA、补偿控制和风险接受状态。Critical/Secret 泄露通常立即阻断；High 按分支和环境策略决定；误报和例外必须有过期时间。

## Jenkins 实现要点

- 扫描命令设置明确 `--exit-code`，不要用 `|| true` 永久绕过。
- `post { always }` 归档原始报告、JSON、扫描器版本和 Commit SHA。
- Jenkins 负责执行门禁；DefectDojo/Jira 负责漏洞生命周期、责任人、SLA 和复测。
- PR 只使用测试凭据，生产凭据不能被任意分支读取。
- 扫描 Agent 与构建 Agent 分离，限制网络和文件系统权限。

## 误报和风险接受

每个例外应记录规则 ID、误报依据、影响资产、责任人、审批人、补偿措施、有效期和复测条件。例外到期后自动重新扫描，不能在 Jenkinsfile 中把规则永久排除。

## 练习任务

构造一个 Trivy HIGH/CRITICAL 结果，分别实现阻断、UNSTABLE 和风险接受三种流程；归档报告并把 Commit、镜像 digest、资产和整改单号写入元数据。

## 关联文件

- `Jenkinsfile`
- `../../04-cicd-capabilities/22-security-gates/`
- `../../07-capstone/52-learning-lab-scenarios/56-security-gate/`

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/

## 分层安全案例

本案例是早期的综合示例。企业项目建议继续学习下面的独立门禁，按 MR、主干和 Release 阶段组合：

- `../41-secret-leak-gate/`：Token、密钥和 Secret 泄露；
- `../42-sca-dependency-gate/`：第三方依赖和 CVE；
- `../43-sast-code-gate/`：源代码静态分析；
- `../44-iac-k8s-gate/`：Kubernetes/IaC 配置；
- `../45-security-composite-gate/`：四类门禁并行汇总。
- https://www.jenkins.io/doc/book/pipeline/pipeline-best-practices/
