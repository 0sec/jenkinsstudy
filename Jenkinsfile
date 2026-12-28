pipeline {
    agent any
    environment {
        APP_NAME = 'learning-web'
        BUILD_LABEL = "${BUILD_NUMBER}-${JOB_NAME}"
    }
    stages {
        stage('Global Environment') {
            steps {
                echo "应用：${env.APP_NAME}"
                echo "构建标签：${env.BUILD_LABEL}"
            }
        }
        stage('Stage Environment') {
            environment {
                TARGET_ENV = 'test'
            }
            steps {
                echo "目标环境：${env.TARGET_ENV}"
            }
        }
    }
}
