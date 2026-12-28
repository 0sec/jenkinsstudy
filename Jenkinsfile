pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 15, unit: 'MINUTES')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/sample-app'
        MANIFEST_DIR = 'k8s/learning-lab/11-devops/sample-app'
        TRIVY_BIN = '/opt/trivy/trivy'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Preflight') {
            steps {
                sh '''
                    set -eu
                    test -d "$APP_DIR"
                    test -d "$MANIFEST_DIR"
                    test -x "$TRIVY_BIN"
                    "$TRIVY_BIN" --version
                '''
            }
        }

        stage('Security Scan Gate') {
            steps {
                sh '''
                    set +e

                    "$TRIVY_BIN" fs \
                        --scanners vuln,misconfig,secret \
                        --severity HIGH,CRITICAL \
                        --format table \
                        --output trivy-fs.txt \
                        --exit-code 1 \
                        --no-progress \
                        "$APP_DIR"
                    fs_status=$?

                    "$TRIVY_BIN" config \
                        --severity HIGH,CRITICAL \
                        --format table \
                        --output trivy-kubernetes.txt \
                        --exit-code 1 \
                        --no-progress \
                        "$MANIFEST_DIR"
                    config_status=$?

                    set -e
                    echo "Trivy filesystem status: $fs_status"
                    echo "Trivy Kubernetes config status: $config_status"

                    if [ "$fs_status" -ne 0 ] || [ "$config_status" -ne 0 ]; then
                        echo '安全门禁失败：存在 HIGH/CRITICAL 发现，或扫描器执行失败。' >&2
                        exit 1
                    fi
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'trivy-*.txt',
                             allowEmptyArchive: true,
                             fingerprint: true
        }
    }
}
