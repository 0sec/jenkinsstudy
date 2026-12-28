pipeline {
    agent {
        label 'linux'
    }
    options {
        timestamps();
        timeout(time: 15, unit: 'MINUTES')
    }
    stages {
        stage('One Agent-side Shell Boundary') {
            steps {
                sh '''
                    set -eu
                    echo "在 Agent 上完成连续命令，减少 Pipeline CPS 开销"
                    mkdir -p reports
                    printf 'status=ok\\n' > reports/summary.txt
                '''
            }
        }
        stage('Small Groovy Decision') {
            steps {
                script {
                    def status = sh(returnStatus: true, script: 'test -s reports/summary.txt')
                    if (status != 0) {
                        error('报告为空，停止流水线')
                    }
                    echo 'Groovy 只做少量流程决策，文件处理留在 Agent。'
                }
            }
        }
    }
    post {
        always {
            archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
        }
    }
}
