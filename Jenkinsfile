pipeline {
    agent any
    stages {
        stage('Use Credential') {
            steps {
                withCredentials([
                    string(credentialsId: 'example-api-token', variable: 'API_TOKEN')
                ]) {
                    sh '''
                        set +x
                        test -n "$API_TOKEN"
                        echo '凭据已注入，未输出凭据内容。'
                    '''
                }
            }
        }
    }
}
