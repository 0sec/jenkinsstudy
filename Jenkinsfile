pipeline {
    agent {
        label 'kubernetes-cli'
    }
    stages {
        stage('Validate') {
            steps {
                sh 'kubectl apply --dry-run=client -f k8s/learning-lab/11-devops/sample-app/'
            }
        }
        stage('Deploy Test') {
            steps {
                sh 'kubectl apply -f k8s/learning-lab/11-devops/sample-app/'
                sh 'kubectl rollout status deployment/sample-app-web -n namespace-k8s-lab --timeout=180s'
            }
        }
    }
    post {
        failure {
            sh 'kubectl get events -n namespace-k8s-lab --sort-by=.lastTimestamp | tail -n 50 || true'
        }
    }
}
