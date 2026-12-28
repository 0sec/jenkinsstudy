pipeline {
    agent {
        label 'security-scanner'
    }

    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 25, unit: 'MINUTES')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/java-app'
        TRIVY_BIN = '/opt/trivy/trivy'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Dependency Inventory') {
            steps {
                sh '''
                    set -eu
                    test -f "$APP_DIR/pom.xml"
                    mvn -B -ntp -f "$APP_DIR/pom.xml" dependency:tree \
                        -DoutputFile=dependency-tree.txt
                '''
            }
        }

        stage('SCA Gate') {
            steps {
                sh '''
                    set +e
                    "$TRIVY_BIN" fs \
                        --scanners vuln \
                        --severity HIGH,CRITICAL \
                        --format json \
                        --output trivy-sca.json \
                        --exit-code 1 \
                        --no-progress \
                        "$APP_DIR"
                    status=$?
                    set -e
                    cat trivy-sca.json || true
                    test "$status" -eq 0
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'dependency-tree.txt,trivy-sca.json', allowEmptyArchive: true, fingerprint: true
        }
    }
}
