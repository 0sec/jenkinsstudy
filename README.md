# 12 when 条件执行

## 作用

`when` 决定一个 Stage 是否执行，常用于区分分支、Tag、PR、环境参数、文件变更和构建原因。条件不满足时 Stage 会被标记为 Skipped，而不是失败。

## 常见条件

```groovy
when { branch 'main' }
when { tag 'release-*' }
when { buildingTag() }
when { changeRequest() }
when { environment name: 'DEPLOY_ENV', value: 'prod' }
when { expression { return params.RUN_SCAN } }
```

## 组合条件

```groovy
when {
    allOf {
        branch 'main'
        expression { return params.DEPLOY_ENV == 'prod' }
    }
}
```

也可以使用 `anyOf` 和 `not`。复杂条件要写成清晰的业务规则，避免一个表达式同时判断分支、用户、环境和多个外部状态。

## `beforeAgent` 与成本控制

默认情况下，Jenkins 可能先分配 Stage Agent，再判断 `when`。对于昂贵的 Kubernetes Pod 或安全扫描节点，可以使用 `beforeAgent true`，让条件先判断，避免无意义地创建 Agent。

```groovy
when {
    beforeAgent true
    branch 'main'
}
```

## 常见错误

- 在普通 Pipeline Job 中使用 `branch`，却期待它像 Multibranch 一样工作。
- 把 `params.X` 当字符串和布尔值混用。
- 用 `when` 做权限控制；它只能控制流程，不能替代 Jenkins RBAC。
- 只按 `latest` Tag 判断生产发布，导致不可追溯。

## 练习任务

配置 dev、test、prod 三种参数，分别让构建、扫描和部署 Stage 按条件运行；再添加 PR 条件，确保 PR 不会执行生产发布。

## 官方资料

- https://www.jenkins.io/doc/book/pipeline/syntax/#when
- https://www.jenkins.io/doc/book/pipeline/multibranch/
