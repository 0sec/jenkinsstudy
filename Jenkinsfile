pipeline {
    agent {
        label 'security-scanner'
    }

    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 35, unit: 'MINUTES')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/java-app'
        IAC_DIR = 'k8s/learning-lab/11-devops/sample-app'
        GITLEAKS_BIN = '/opt/gitleaks/gitleaks'
        TRIVY_BIN = '/opt/trivy/trivy'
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

        stage('Tool Check') {
            steps {
                sh '''
                    set -eu
                    test -x "$GITLEAKS_BIN"
                    test -x "$TRIVY_BIN"
                    test -x "$SAST_BIN"
                    test -e "$SAST_CONFIG"
                    command -v mvn >/dev/null
                    command -v kubectl >/dev/null
                '''
            }
        }

        stage('Security Gates in Parallel') {
            parallel {
                stage('Secret Gate') {
                    steps {
                        sh '''
                            set +e
                            "$GITLEAKS_BIN" detect --source . --redact --no-banner \
                                --exit-code 1 --report-format sarif --report-path secret-gitleaks.sarif
                            a=$?
                            "$TRIVY_BIN" fs --scanners secret --severity HIGH,CRITICAL \
                                --format sarif --output secret-trivy.sarif --exit-code 1 --no-progress .
                            b=$?
                            set -e
                            test "$a" -eq 0 && test "$b" -eq 0
                        '''
                    }
                }

                stage('SCA Gate') {
                    steps {
                        sh '''
                            set +e
                            mvn -B -ntp -f "$APP_DIR/pom.xml" dependency:tree \
                                -DoutputFile=sca-dependency-tree.txt
                            tree_status=$?
                            "$TRIVY_BIN" fs --scanners vuln --severity HIGH,CRITICAL \
                                --format sarif --output sca-trivy.sarif --exit-code 1 --no-progress "$APP_DIR"
                            scan_status=$?
                            set -e
                            test "$tree_status" -eq 0 && test "$scan_status" -eq 0
                        '''
                    }
                }

                stage('SAST Gate') {
                    steps {
                        sh '''
                            set -eu
                            "$SAST_BIN" scan --config "$SAST_CONFIG" --sarif \
                                --output sast.sarif --error "$APP_DIR/src"
                        '''
                    }
                }

                stage('IaC Gate') {
                    steps {
                        sh '''
                            set +e
                            kubectl kustomize "$IAC_DIR" > iac-rendered.yaml
                            render_status=$?
                            "$TRIVY_BIN" config --severity HIGH,CRITICAL \
                                --format sarif --output iac-trivy.sarif --exit-code 1 \
                                --no-progress "$IAC_DIR"
                            scan_status=$?
                            set -e
                            test "$render_status" -eq 0 && test "$scan_status" -eq 0
                        '''
                    }
                }
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: '*.sarif,*dependency-tree.txt,iac-rendered.yaml',
                             allowEmptyArchive: true,
                             fingerprint: true
        }
    }
}
