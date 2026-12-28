pipeline {
    agent {
        label 'k8s-jenkins-agent'
    }
    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        skipDefaultCheckout(true)
    }
    stages {
        stage('Agent Preflight') {
            steps {
                sh '''
                    set -eux
                    id
                    uname -a
                    java -version || true
                    kubectl version --client=true || true
                    trivy --version || true
                '''
            }
        }
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }
        stage('Build in Ephemeral Agent') {
            steps {
                sh 'echo "在 Kubernetes 动态 Agent 中执行构建，不使用宿主机 Docker Socket"'
            }
        }
    }
    post {
        always {
            echo 'Agent Pod 由 Jenkins Kubernetes 插件负责回收。'
        }
    }
}
