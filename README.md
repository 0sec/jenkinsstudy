# 37 安全案例：Token、密钥和 Secret 泄露门禁

## 防护目标

阻止以下内容进入 Git、构建上下文或制品：

- GitLab、Harbor、云平台和数据库 Token；
- PEM 私钥、SSH 私钥、证书私钥；
- JWT、Basic Auth、Webhook Secret；
- `.env`、配置文件和脚本中的密码；
- 高熵字符串和已知 Secret 格式。

## 工具分工

| 工具 | 作用 |
|---|---|
| Gitleaks | Git 历史和工作区 Secret 检测，报告使用 `--redact` |
| Trivy secret scanner | 文件系统中的 Secret 规则补充检查 |
| GitLab Secret Detection | SCM 侧早期反馈，不能替代 Jenkins 门禁 |

## 前置条件

- `security-scanner` Agent 安装 `/opt/gitleaks/gitleaks` 和 `/opt/trivy/trivy`；
- Script Path：`jenkins/05-enterprise-cases/41-secret-leak-gate/Jenkinsfile`；
- 不要在练习中使用真实 Secret。需要测试时使用专门的假值，并确保不提交到共享分支。

## 为什么两种扫描都要保留

不同扫描器的规则、Git 历史覆盖范围和误报处理不同。Gitleaks 适合 Git 历史和高熵规则，Trivy 可作为文件系统扫描补充。发现泄露后不能只删除当前文件：如果 Secret 已进入 Git 历史，必须立即吊销/轮换真实凭据，再清理历史。

## 故障练习

1. 在临时分支加入假 Token，确认两个报告都能生成。
2. 把假 Token 放入已删除文件的 Git 历史，观察 `--source .` 的检测差异。
3. 让扫描报告包含敏感文本，讨论为什么必须使用脱敏报告和最小归档权限。
4. 设计误报例外：规则、文件路径、责任人、过期时间和评审记录必须齐全，不能全局关闭扫描。

## 发生真实泄露时的处置顺序

1. 立即吊销或轮换 Secret；
2. 确认访问日志和影响范围；
3. 阻断当前构建和发布；
4. 清理 Git 历史并通知相关仓库使用者；
5. 记录事件、根因和预防措施；
6. 恢复流水线前验证新凭据和扫描规则。

## 思考题

### 问题 1：为什么删除文件后还必须轮换 Token？

参考答案：Secret 可能已经进入 Git 历史、Jenkins workspace、日志、缓存或制品，删除当前文件不能撤销已发生的暴露。

### 问题 2：为什么报告要脱敏？

参考答案：扫描报告本身也可能成为 Secret 的传播渠道；归档报告应限制访问并尽量只保留位置、规则和摘要。
