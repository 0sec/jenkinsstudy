# 04 Agent 执行节点

## Controller 与 Agent

Jenkins Controller 负责保存配置、调度构建、解析 Pipeline 和展示结果；Agent 负责真正执行 `sh`、`bat`、编译、测试、扫描和部署命令。生产环境应尽量避免在 Controller 上执行构建，通常将 Controller 执行器设置为 0，把能力放到专用 Agent。

## 常见 Agent 写法

```groovy
agent any
agent { label 'linux' }
agent { label 'windows' }
agent none
```

`agent none` 表示 Pipeline 不默认分配节点，必须在每个 Stage 中单独指定 Agent。适合不同阶段使用不同操作系统或不同安全边界的场景。

## Agent 标签设计

推荐按能力而不是按机器名打标签：

| 标签 | 用途 | 典型工具 |
|---|---|---|
| `linux` | 通用构建 | Git、JDK、Maven |
| `windows` | Windows 编译 | PowerShell、MSBuild |
| `security-scanner` | 安全扫描 | Trivy、Semgrep、SCA |
| `kubernetes-cli` | 集群操作 | kubectl、helm |
| `linux-docker` | 镜像构建 | Docker/BuildKit |

## 工作区与安全

每个 Agent 都有工作区和执行器。构建结束要清理敏感文件；不同信任级别的代码不要复用同一高权限 Agent；PR 构建不要挂载宿主机 Docker Socket，也不要直接获得生产 kubeconfig。

## 常见问题

- 找不到 Agent：检查标签是否拼写一致、节点是否在线、执行器是否有空闲。
- 命令找不到：Jenkins 服务账号的 PATH 可能与交互式用户不同。
- Windows 和 Linux 命令混用：Windows 使用 `bat`/`powershell`，Linux 使用 `sh`。
- Agent 无法连接 Controller：检查 Java、网络、WebSocket/Inbound Agent 配置和证书。

## 练习任务

分别用 `linux`、`windows`、`security-scanner` 标签运行本目录 Jenkinsfile，记录节点、工作区、工具版本和权限差异。

## 官方资料

- https://www.jenkins.io/doc/book/using/using-agents/
- https://www.jenkins.io/doc/book/pipeline/docker/
