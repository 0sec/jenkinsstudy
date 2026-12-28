pipeline {
    agent {
        label 'linux'
    }
    options {
        timestamps();
        timeout(time: 15, unit: 'MINUTES')
    }
    parameters {
        booleanParam(name: 'RUN_REMOTE_LINT', defaultValue: false, description: '调用 Jenkins Declarative Linter')
        string(name: 'JENKINS_URL', defaultValue: 'https://jenkins.devsecops.test', description: '仅用于远程校验')
    }
    stages {
        stage('Local Inventory') {
            steps {
                sh '''
                    set -eu
                    test -f Jenkinsfile
                    echo '待校验文件:'
                    find . -maxdepth 3 -name Jenkinsfile -type f -print | sort
                '''
            }
        }
        stage('Offline Lint') {
            steps {
                sh '''
                    if command -v jenkins-lint >/dev/null 2>&1; then
                        jenkins-lint Jenkinsfile
                    else
                        echo '未安装 jenkins-lint，生产项目应在开发工具链中安装后执行。'
                    fi
                '''
            }
        }
        stage('Remote Declarative Lint') {
            when {
                expression {
                    return params.RUN_REMOTE_LINT
                }
            }
            steps {
                withCredentials([usernamePassword(credentialsId: 'jenkins-lint-user',
                    usernameVariable: 'LINT_USER', passwordVariable: 'LINT_TOKEN')]) {
                    sh '''
                        set -eu
                        curl --fail --silent --show-error \
                          --user "$LINT_USER:$LINT_TOKEN" \
                          -F 'jenkinsfile=<Jenkinsfile' \
                          "$JENKINS_URL/pipeline-model-converter/validate"
                    '''
                }
            }
        }
    }
}
