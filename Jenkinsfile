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
        IAC_DIR = 'k8s/learning-lab/11-devops/sample-app'
        TRIVY_BIN = '/opt/trivy/trivy'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Render Kubernetes Manifests') {
            steps {
                sh '''
                    set -eu
                    kubectl kustomize "$IAC_DIR" > kustomize-rendered.yaml
                    test -s kustomize-rendered.yaml
                '''
            }
        }

        stage('IaC Security Gate') {
            steps {
                sh '''
                    set +e
                    "$TRIVY_BIN" config \
                        --severity HIGH,CRITICAL \
                        --format sarif \
                        --output trivy-iac.sarif \
                        --exit-code 1 \
                        --no-progress \
                        "$IAC_DIR"
                    status=$?
                    set -e
                    test "$status" -eq 0
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'kustomize-rendered.yaml,trivy-iac.sarif', allowEmptyArchive: true, fingerprint: true
        }
    }
}
