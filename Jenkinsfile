pipeline {
    agent {
        label 'linux'
    }
    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds(abortPrevious: true)
        preserveStashes(buildCount: 5)
        skipStagesAfterUnstable()
    }
    stages {
        stage('Retryable Preflight') {
            options {
                timeout(time: 3, unit: 'MINUTES');
                retry(2)
            }
            steps {
                sh 'echo "仅对可重复的环境检查使用 retry"'
            }
        }
        stage('Quality') {
            steps {
                catchError(buildResult: 'UNSTABLE', stageResult: 'UNSTABLE', message: '质量检查未通过') {
                    sh 'echo "示例：执行测试或质量平台检查"'
                }
            }
        }
        stage('Release Milestone') {
            steps {
                milestone ordinal: 10, label: 'before-release'
                stash name: 'release-metadata', text: "build=${env.BUILD_NUMBER}"
            }
        }
        stage('Deploy') {
            steps {
                sh 'echo "只有通过质量门禁和最新 milestone 的构建才能发布"'
            }
        }
    }
}
