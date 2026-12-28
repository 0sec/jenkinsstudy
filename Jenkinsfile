pipeline {
    agent any
    options {
        timestamps()
        timeout(time: 10, unit: 'MINUTES')
    }
    environment {
        LESSON = '03-pipeline-structure'
    }
    stages {
        stage('Build') {
            steps {
                echo "当前模块：${env.LESSON}"
            }
        }
        stage('Test') {
            steps {
                echo '执行测试步骤。'
            }
        }
    }
    post {
        always {
            echo "构建状态：${currentBuild.currentResult}"
        }
    }
}
