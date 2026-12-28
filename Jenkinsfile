pipeline {
    agent {
        label 'security-scanner'
    }
    options {
        timestamps();
        timeout(time: 15, unit: 'MINUTES')
    }
    parameters {
        booleanParam(name: 'PRODUCTION_ACTION', defaultValue: false, description: '是否执行受控生产操作')
    }
    stages {
        stage('Safe Credential Usage') {
            steps {
                withCredentials([string(credentialsId: 'example-api-token', variable: 'API_TOKEN')]) {
                    sh '''
                        set +x
                        test -n "$API_TOKEN"
                        echo '凭据已注入到进程环境，未直接写入 Jenkinsfile。'
                    '''
                }
            }
        }
        stage('Production Approval') {
            when {
                expression {
                    return params.PRODUCTION_ACTION
                }
            }
            input {
                message '确认已完成变更评审、风险确认和回滚准备？'
                ok '批准受控操作'
                submitter 'security-admin,release-manager'
            }
            steps {
                echo '审批通过后才允许执行生产动作。'
            }
        }
    }
}
