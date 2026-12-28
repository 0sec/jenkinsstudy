pipeline {
    agent any
    stages {
        stage('Approval') {
            input {
                message '是否允许继续执行示例发布？'
                ok '确认继续'
                submitter 'release-manager'
            }
            steps {
                echo '审批通过，继续执行。'
            }
        }
    }
}
