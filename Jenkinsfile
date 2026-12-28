pipeline {
    agent any
    stages {
        stage('Post Demo') {
            steps {
                echo '模拟构建步骤'
            }
        }
    }
    post {
        always {
            echo 'always：无论结果如何都执行'
        }
        success {
            echo 'success：构建成功'
        }
        failure {
            echo 'failure：构建失败'
        }
        cleanup {
            echo 'cleanup：最后清理动作'
        }
    }
}
