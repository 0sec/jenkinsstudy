pipeline {
    agent {
        label 'security-scanner'
    }
    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        skipDefaultCheckout(true)
    }
    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }
        stage('Trivy Filesystem Scan') {
            steps {
                sh '''
                    set +e
                    trivy fs --scanners vuln,misconfig,secret \
                      --severity HIGH,CRITICAL --format table \
                      --output trivy-fs.txt --exit-code 1 --no-progress .
                    fs_status=$?

                    trivy config --severity HIGH,CRITICAL \
                      --format table --output trivy-config.txt \
                      --exit-code 1 --no-progress .
                    config_status=$?

                    test "$fs_status" -eq 0 && test "$config_status" -eq 0
                '''
            }
        }
    }
    post {
        always {
            archiveArtifacts artifacts: 'trivy-*.txt', allowEmptyArchive: true, fingerprint: true
        }
    }
}
