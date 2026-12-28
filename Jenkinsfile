pipeline {
    agent {
        label 'security-scanner'
    }

    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 15, unit: 'MINUTES')
    }

    environment {
        GITLEAKS_BIN = '/opt/gitleaks/gitleaks'
        TRIVY_BIN = '/opt/trivy/trivy'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Tool Check') {
            steps {
                sh 'test -x "$GITLEAKS_BIN" && test -x "$TRIVY_BIN"'
            }
        }

        stage('Secret and Token Scan') {
            steps {
                sh '''
                    set +e
                    "$GITLEAKS_BIN" detect \
                        --source . \
                        --redact \
                        --no-banner \
                        --exit-code 1 \
                        --report-format sarif \
                        --report-path gitleaks-secret.sarif
                    gitleaks_status=$?

                    "$TRIVY_BIN" fs \
                        --scanners secret \
                        --severity HIGH,CRITICAL \
                        --format sarif \
                        --output trivy-secret.sarif \
                        --exit-code 1 \
                        --no-progress \
                        .
                    trivy_status=$?
                    set -e

                    echo "Gitleaks status: $gitleaks_status"
                    echo "Trivy secret status: $trivy_status"
                    if [ "$gitleaks_status" -ne 0 ] || [ "$trivy_status" -ne 0 ]; then
                        echo 'Secret/token 门禁失败；报告已脱敏并归档。' >&2
                        exit 1
                    fi
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: '*secret.sarif', allowEmptyArchive: true, fingerprint: true
        }
    }
}
