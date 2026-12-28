pipeline {
    agent {
        label 'security-scanner'
    }
    stages {
        stage('Filesystem Scan') {
            steps {
                sh '''
                    set +e
                    trivy fs --scanners vuln,misconfig,secret \
                        --severity HIGH,CRITICAL --format table \
                        --output trivy-fs.txt --exit-code 1 --no-progress .
                    status=$?
                    set -e
                    test "$status" -eq 0
                '''
            }
        }
        stage('Kubernetes Config Scan') {
            steps {
                sh 'trivy config --severity HIGH,CRITICAL --exit-code 1 k8s/learning-lab/11-devops/sample-app'
            }
        }
    }
    post {
        always {
            archiveArtifacts artifacts: 'trivy-*.txt', allowEmptyArchive: true, fingerprint: true
        }
    }
}
