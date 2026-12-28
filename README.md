# 18 input 人工审批

## 作用

`input` 在流水线中暂停并等待用户确认，常用于生产发布、风险接受、数据库变更和高风险安全例外。它是流程审批点，不是权限模型的替代品。

## 基本用法

```groovy
stage('Production Approval') {
    input {
        message '确认发布到生产环境？'
        ok '批准发布'
        submitter 'release-manager,change-owner'
    }
    steps { echo '审批通过' }
}
```

## 传递审批参数

`input` 可以要求审批人填写版本、变更单或风险说明。输入值必须校验，不能直接拼接到 Shell、kubectl 或 SQL 命令中。

## 必须增加超时

审批无人处理会长期占用构建和资源。建议使用 Stage 级 `options { timeout(...) }`，超时后自动中止并通知责任人。

## 企业审批流程

```text
自动构建/扫描 -> 变更评审 -> input 审批 -> 发布 -> 健康检查
                                      └-> 失败时回滚或人工处置
```

生产审批应绑定环境、镜像 digest、扫描结果、变更单、发布窗口和回滚方案。不要仅审批“发布按钮”，而要让审批人能看到实际发布内容。

## 安全注意事项

- `submitter` 只写允许审批的用户或组。
- 不能让构建参数绕过审批直接选择生产。
- 任何人都可以提交 PR 时，不能把 `input` 当作唯一的生产权限控制。
- 审批历史和操作人要纳入审计。

## 练习任务

给 test 和 prod 增加不同审批人，设置 10 分钟超时，测试批准、拒绝、超时和中止四种结果。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#input
- https://www.jenkins.io/doc/pipeline/steps/pipeline-input-step/
