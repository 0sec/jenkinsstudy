pipeline {
    agent any
    stages {
        stage('Small Dynamic Logic') {
            steps {
                script {
                    def services = ['user-service', 'order-service', 'payment-service']
                    services.each {
                        service -> echo "检查服务：${service}"
                    }
                }
            }
        }
        stage('Shared Library Boundary') {
            steps {
                echo '复杂安全扫描、部署和通知逻辑应迁移到 Shared Library。'
                // @Library('company-pipeline-library') _ 应在 Jenkinsfile 顶部配置。
            }
        }
    }
}
