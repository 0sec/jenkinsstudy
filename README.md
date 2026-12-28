# 31 企业案例：Jenkins 将 Maven 制品发布到 Nexus

## 业务目标

场景 24 只把 JAR 归档在 Jenkins 构建记录中。本案例继续向前一步：Jenkins 构建并测试 `devsecops-pipeline/java-app`，把 JAR 和 POM 发布到 Nexus Maven 仓库，再通过 Nexus 的 `maven-metadata.xml` 验证制品确实存在。

```text
GitLab checkout
  → Maven clean verify
  → JUnit 报告
  → 生成临时 Maven settings.xml
  → deploy-file 发布 JAR + POM
  → Nexus maven-metadata.xml 验证
  → Jenkins 归档构建证据
```

本案例使用 `0.0.1-SNAPSHOT` 和 `maven-snapshots`，不把 SNAPSHOT 发布到 release 仓库。

## 与 Harbor 的区别

| 制品 | 典型内容 | 仓库 | 发布方式 |
|---|---|---|---|
| Maven 制品 | JAR、POM、sources、javadoc | Nexus Maven repository | `mvn deploy` 或 `deploy-file` |
| 容器制品 | 镜像层、manifest、digest | Harbor/OCI Registry | `docker push`、Kaniko 或 BuildKit |

JAR 放到 Nexus 后，可以被其他 Maven 项目作为依赖使用；容器镜像放到 Harbor 后，Kubernetes 节点通过镜像拉取使用。两者都属于构建制品，但协议、版本规则、认证方式和验证方法不同。

## 前置条件

### Nexus

准备一个 Maven hosted repository：

| 配置项 | 本案例值 |
|---|---|
| Nexus 地址 | `https://nexus.devsecops.test` |
| 仓库 | `maven-snapshots` |
| 发布目录 | `/repository/maven-snapshots/` |
| 坐标 | `com.example.devsecops:java-app:0.0.1-SNAPSHOT` |

如果你的 Nexus 使用不同域名或仓库名，修改 Jenkinsfile 中的 `NEXUS_BASE_URL`、`NEXUS_REPOSITORY` 和 `NEXUS_CA_CERT`。

### Jenkins Agent

Agent 需要：

- JDK 17；
- Maven；
- `curl`；
- 能解析和访问 `nexus.devsecops.test`；
- 操作系统 CA 和 Java truststore 都信任本地 Caddy/Nexus HTTPS 根证书。

仅仅让 `curl --cacert` 信任 CA 还不够，Maven 使用 JVM truststore。若出现 `PKIX path building failed`，应把根证书导入 Jenkins Agent 使用的 Java truststore，或为 Maven 配置受控的 truststore；不要使用 `-Dmaven.wagon.http.ssl.insecure=true` 绕过校验。

### Jenkins 凭据

创建：

| Credential ID | 类型 | 权限 |
|---|---|---|
| `nexus-maven` | Username with password | 只允许发布目标 Maven 仓库；不要授予 Nexus 管理员权限 |

Jenkinsfile 通过 `withCredentials` 注入 `NEXUS_USER` 和 `NEXUS_PASSWORD`。临时 `nexus-settings.xml` 只保存 `${env.NEXUS_USER}` 和 `${env.NEXUS_PASSWORD}` 引用，构建结束后删除；密码不能写进 Git。

## 配置 Jenkins 任务

任务选择 **Pipeline script from SCM**，Script Path 设置为：

```text
jenkins/05-enterprise-cases/35-nexus-maven-publish/Jenkinsfile
```

Jenkinsfile 使用 `linux` Agent 标签。如果你的 Agent 标签不同，改成实际标签，或删除 `label` 让 Jenkins 使用任意可用 Agent。

## 阶段讲解

### 1. Checkout 和 Preflight

除了检查 JDK、Maven、curl 和 CA 文件，还检查 `pom.xml` 中存在 `0.0.1-SNAPSHOT`。这能阻止“流水线以为发布的是 A 版本，实际 POM 却是 B 版本”的低级错误。

### 2. Build and Test

```bash
mvn -B -ntp clean verify
```

先完成编译和测试，再发布制品。Jenkins 的 `post { always }` 会收集 JUnit XML，即使测试失败也能查看报告。

### 3. Prepare Maven Settings

Maven 需要通过 `server.id` 找到凭据：

```xml
<server>
  <id>nexus</id>
  <username>${env.NEXUS_USER}</username>
  <password>${env.NEXUS_PASSWORD}</password>
</server>
```

这个 `id` 必须与 `deploy-file` 的 `-DrepositoryId=nexus` 一致。不要把用户名密码直接拼入仓库 URL，因为它们可能出现在日志、进程列表或错误信息中。

### 4. Publish JAR and POM

本案例调用固定版本的 Maven Deploy Plugin：

```bash
mvn org.apache.maven.plugins:maven-deploy-plugin:3.1.4:deploy-file \
  -Dfile=target/java-app-0.0.1-SNAPSHOT.jar \
  -DpomFile=devsecops-pipeline/java-app/pom.xml \
  -DrepositoryId=nexus \
  -Durl=https://nexus.devsecops.test/repository/maven-snapshots/ \
  -DgeneratePom=false
```

使用 `deploy-file` 的好处是本项目不需要为了教学而改写 `pom.xml` 的 `distributionManagement`。它会使用现有 POM 发布坐标和 JAR，并由 Nexus 维护 Maven metadata。

### 5. Verify Nexus Component

发布后，流水线通过下面的 URL 检查 Nexus metadata：

```text
https://nexus.devsecops.test/repository/maven-snapshots/
  com/example/devsecops/java-app/0.0.1-SNAPSHOT/maven-metadata.xml
```

验证 metadata 比只看 `mvn` 返回成功更可靠，因为网络中断、权限错误或仓库路由错误可能导致“构建成功但制品没有进入目标仓库”。

也可以在 Nexus UI 中按 GAV 搜索：

```text
Group:    com.example.devsecops
Name:     java-app
Version:  0.0.1-SNAPSHOT
```

## Snapshot 和 Release 规则

| 类型 | 版本示例 | 仓库 | 特点 |
|---|---|---|---|
| Snapshot | `0.0.1-SNAPSHOT` | `maven-snapshots` | 可产生时间戳版本，适合开发验证 |
| Release | `0.0.1` | `maven-releases` | 通常不可覆盖，适合正式发布 |

正式 Release 不应直接复用本案例的 Snapshot 配置。需要先把项目版本改为非 `-SNAPSHOT`，再把目标仓库改成 `maven-releases`，并在发布前增加人工审批、变更单或版本检查。Nexus 中已经存在的 Release 通常不能覆盖，发布错误时应修正版本并重新发布，而不是反复覆盖同一版本。

## 常见故障

| 现象 | 可能原因 | 排查方向 |
|---|---|---|
| `401 Unauthorized` | 用户名密码错误或凭据 ID 错误 | Jenkins Credentials、Nexus 用户状态 |
| `403 Forbidden` | 用户能登录但没有目标仓库发布权限 | Nexus role、repository privilege |
| `PKIX path building failed` | JVM 不信任 HTTPS 根证书 | Java truststore 和 Agent CA 配置 |
| `400 Repository version policy` | SNAPSHOT 推到 release 或反之 | 检查版本后缀和目标仓库 |
| `409 Conflict` | Release 版本已经存在，仓库禁止覆盖 | 使用新版本或执行受控回滚 |
| metadata 验证 404 | 仓库 URL、GAV 或版本错误 | Nexus UI、URL 编码、POM 坐标 |
| JAR 成功但依赖方无法下载 | POM 未发布或依赖仓库不可达 | 检查 Nexus 中 POM 和代理仓库 |

## 练习任务

1. 把 `nexus-maven` 改成只读凭据，观察 401/403 发生在哪个阶段。
2. 故意把 `NEXUS_REPOSITORY` 改成 `maven-releases`，保持 `0.0.1-SNAPSHOT`，观察 Nexus 的版本策略错误。
3. 在 JAR 发布成功后临时改错验证 URL，理解“发布成功”和“验证成功”是两个门禁。
4. 给项目增加 `sources` JAR，并扩展 `deploy-file` 参数，验证 Nexus 中是否出现多个 classifier。
5. 把 `nexus-maven` 凭据从项目级权限改成仓库级最小权限，记录权限变化对流水线的影响。

## 回滚与清理

Snapshot 清理应使用 Nexus 的 Blob Store/Repository cleanup policy，避免 Jenkins 每次构建都调用删除接口。Release 不建议删除后重发同版本；应使用新版本或按组织审批流程处理。

本案例只会在 Jenkins workspace 中生成临时 `nexus-settings.xml`，流水线结束会删除它；Jenkins 归档的 JAR、JUnit 和 Nexus metadata 则按构建保留策略管理。

## 关联文件

- `../28-gitlab-maven-ci/`：基础 Maven CI
- `../29-docker-harbor/`：容器镜像发布 Harbor
- `../../../devsecops-pipeline/java-app/`：本案例使用的 Java 项目
- `../../../devsecops-overrides/nexus.compose.override.yml`：本地 Nexus 端口覆盖示例

## 思考题与参考答案

### 问题 1：为什么 Jenkins 归档 JAR 不能替代 Nexus？

参考答案：Jenkins 归档服务于构建记录和短期追溯，不是面向 Maven 依赖解析的制品仓库。Nexus 提供 Maven 坐标、metadata、权限、代理、保留策略和统一下载入口。

### 问题 2：为什么需要同时发布 JAR 和 POM？

参考答案：JAR 是字节码制品，POM 描述坐标、依赖和元数据。只发布 JAR 会让下游 Maven 项目无法正确解析依赖关系。

### 问题 3：为什么 Release 版本通常不能覆盖？

参考答案：不可覆盖保证同一个版本坐标始终对应同一内容，便于审计、复现和回滚。开发阶段需要变化内容时使用新的 Snapshot 或新的 Release 版本。
