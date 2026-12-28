# 36 Jenkins 备份、恢复与灾备演练

## 备份目标

Jenkins 的可恢复性不只是备份一个 Docker Volume。需要根据 RTO/RPO 识别配置、Job、插件、构建记录、归档制品、凭据恢复所需密钥和外部系统依赖。

## 应备份的内容

- `$JENKINS_HOME/*.xml` 和 Job 配置。
- Jenkinsfile、JCasC、插件清单和版本基线。
- 重要构建记录、审计记录和长期归档制品索引。
- Controller 版本、Agent 镜像、工具版本和证书清单。
- 恢复操作手册、依赖系统地址和验证脚本。

## 不要混在普通备份中的内容

Jenkins 加密凭据依赖 `$JENKINS_HOME/secrets/` 等密钥材料。密钥需要单独、加密、访问受控地保存；如果备份文件和解密材料同时泄露，攻击者可能获得 Jenkins 及其外部系统访问能力。备份策略必须平衡“能恢复”和“备份泄露风险”。

## 通常不必作为核心备份

Agent 工作区一般可以重新 checkout；临时构建缓存可以重新生成；长期制品应由 Harbor/Nexus/Artifactory/对象存储负责保存，而不是无限占用 Jenkins 本地磁盘。

## 恢复演练

定期在隔离 Jenkins 实例恢复：启动 Controller、加载插件、恢复配置和 Job、接入测试凭据、连接 Agent、执行一条关键 Pipeline、检查审计和通知，再记录实际 RTO/RPO 与失败项。

## 练习任务

使用上级 `../46-platform-config/backup-policy.md` 制定测试环境备份计划，模拟丢失 Controller 后恢复 Job、插件清单和 Agent 连接，并输出演练报告。

## 官方资料

- https://www.jenkins.io/doc/book/system-administration/backing-up/
- https://www.jenkins.io/doc/book/managing/casc/
