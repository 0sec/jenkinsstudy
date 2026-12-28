# 21 DevSecOps 安全门禁

## 门禁不是“把所有漏洞都阻断”

安全门禁的目标是把可接受风险、不可接受风险和需要人工评审的风险区分开，并让结果可追溯。门禁应结合漏洞严重性、可利用性、资产暴露面、是否在 CISA KEV、修复 SLA、误报和风险接受记录决定最终动作。

## 推荐扫描层次

```text
源码/依赖：SAST、SCA、Secret Scan
构建配置：Dockerfile、IaC、Kubernetes misconfiguration
镜像：OS/语言包漏洞、恶意文件、签名和来源
部署前：DAST、API 测试、策略校验
运行期：镜像漂移、配置变化、告警和漏洞复测
```

## 阻断策略示例

| 检查 | 开发分支 | 主干 | 生产发布 |
|---|---|---|---|
| Critical 漏洞 | 阻断 | 阻断 | 阻断 |
| High 漏洞 | 告警/按例外 | 通常阻断 | 阻断 |
| Medium | 记录 | SLA 跟踪 | 结合风险接受 |
| Secret 泄露 | 立即阻断 | 立即阻断 | 立即阻断 |
| 错误配置 | 视策略 | 阻断高危 | 阻断高危 |

## Jenkins 实现

扫描命令使用明确的 `--exit-code`，并在 `post { always }` 中归档 JSON/HTML/TXT 报告。阻断与报告入库要分离：Jenkins 负责执行门禁，DefectDojo/Jira 负责生命周期、责任人、SLA、风险接受和复测闭环。

## 误报与例外

例外必须记录规则 ID、原因、影响范围、责任人、审批人、过期时间和补偿控制。不要在 Jenkinsfile 里永久添加 `|| true` 或把扫描结果直接忽略。

## 企业落地检查表

- 扫描器运行在隔离的 `security-scanner` Agent。
- PR 不获得生产凭据和生产 kubeconfig。
- 报告包含 Commit SHA、镜像 Tag/Digest、扫描器版本和规则版本。
- 门禁结果能关联到业务系统、资产、负责人和整改单。
- 失败后仍能查看报告，且有复测和关闭条件。

## 练习任务

让 Trivy filesystem/config 扫描分别输出报告，构造 HIGH/CRITICAL 结果，比较阻断、UNSTABLE 和风险接受三种处理方式。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- https://www.jenkins.io/doc/book/pipeline/pipeline-best-practices/
