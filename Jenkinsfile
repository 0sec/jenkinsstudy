pipeline {
    agent any
    stages {
        stage('Hello Jenkins') {
            steps {
                echo "项目：${env.JOB_NAME}"
                echo "构建编号：${env.BUILD_NUMBER}"
                echo '这是第一个 Jenkinsfile Pipeline。'
            }
        }
    }
}
