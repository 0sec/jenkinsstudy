pipeline {
    agent {
        label 'linux'
    }
    options {
        timestamps()
        disableConcurrentBuilds()
        overrideIndexTriggers(true)
    }
    stages {
        stage('Branch Context') {
            steps {
                echo "BRANCH_NAME=${env.BRANCH_NAME ?: 'not-multibranch'}"
                echo "CHANGE_ID=${env.CHANGE_ID ?: 'not-a-change-request'}"
                echo "CHANGE_TARGET=${env.CHANGE_TARGET ?: 'n/a'}"
            }
        }
        stage('PR Validation') {
            when {
                changeRequest()
            }
            steps {
                sh 'echo "执行 PR 构建、单元测试和安全扫描；禁止部署生产"'
            }
        }
        stage('Mainline Build') {
            when {
                anyOf {
                    branch 'main';
                    branch 'devsecops'
                }
            }
            steps {
                sh 'echo "主干分支执行完整构建和发布前检查"'
            }
        }
    }
}
