pipeline {
    agent {
        label 'security-scanner'
    }

    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        SOURCE_DIR = 'devsecops-pipeline/java-app/src'
        SAST_BIN = '/opt/semgrep/semgrep'
        SAST_CONFIG = '/opt/semgrep/rules/java'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('SAST Gate') {
            steps {
                sh '''
                    set -eu
                    test -d "$SOURCE_DIR"
                    test -x "$SAST_BIN"
                    test -e "$SAST_CONFIG"
                    "$SAST_BIN" scan \
                        --config "$SAST_CONFIG" \
                        --sarif \
                        --output sast.sarif \
                        --error \
                        "$SOURCE_DIR"
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'sast.sarif', allowEmptyArchive: true, fingerprint: true
        }
    }
}
