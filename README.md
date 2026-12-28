# 34 Jenkins 平台运维、插件与 JCasC

## Controller 运维模型

Controller 保存 Job、凭据、插件和构建状态，负责调度、队列和 Pipeline 编排；Agent 承担实际工作。生产 Controller 通常设置为 0 个执行器，并通过标签把编译、Windows、扫描、Docker、Kubernetes 等能力分配给专用 Agent。

## 插件治理

插件是 Jenkins 的运行时依赖，不能只在 UI 上随意安装。企业应维护插件清单、版本基线、依赖关系、漏洞状态、升级窗口、测试环境和回滚方案。升级 Jenkins LTS 时，要在隔离环境验证 Pipeline、凭据、SCM、Agent 和通知插件。

## JCasC

Jenkins Configuration as Code 使用 YAML 管理 Controller 配置，可纳入 Git 评审和审计。建议管理系统消息、执行器、全局配置、工具、Agent Cloud、授权策略和插件相关配置；真实 Secret 不直接写入 YAML，应通过外部 Secret 或环境变量提供。

上级 `../46-platform-config/` 目录中的 `casc/jenkins.yaml` 是无敏感信息样例，`plugins.txt` 是能力清单，实际版本必须结合 Jenkins LTS 和测试结果确定。

## 平台上线清单

- Controller 禁止承载普通构建。
- Agent 按能力、信任级别和网络区域打标签。
- 插件和核心版本有清单、负责人和回滚包。
- JCasC、Job DSL 或 SCM 管理配置，避免只依赖手工 UI。
- 日志、审计、备份、监控和证书轮换有负责人。
- Controller、Agent、Harbor、GitLab 和 Kubernetes 之间的网络策略最小化。

## 练习任务

用本目录 JCasC 样例启动隔离 Jenkins，设置 Controller 执行器为 0，再配置一个 Linux Agent；故意停用一个插件，记录依赖影响和恢复方法。

## 官方资料

- https://www.jenkins.io/doc/book/using/using-agents/
- https://www.jenkins.io/doc/book/managing/plugins/
- https://www.jenkins.io/doc/book/managing/casc/
