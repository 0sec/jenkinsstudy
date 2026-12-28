pipeline {
    agent {
        label 'linux'
    }
    options {
        timestamps();
        timeout(time: 10, unit: 'MINUTES')
    }
    stages {
        stage('Validate Platform-as-Code Inputs') {
            steps {
                sh '''
                    set -eu
                    test -f jenkins/06-platform-governance/46-platform-config/casc/jenkins.yaml
                    test -f jenkins/06-platform-governance/46-platform-config/plugins.txt
                    echo 'JCasC 和插件清单存在，后续由平台发布流程应用。'
                '''
            }
        }
        stage('Review Change') {
            steps {
                echo '平台变更应经过代码评审、插件兼容性验证和回滚演练。'
            }
        }
    }
}
