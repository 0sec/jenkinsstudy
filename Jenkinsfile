pipeline {
    agent {
        label 'windows'
    }
    stages {
        stage('Tool Check') {
            steps {
                bat '''
                    java -version
                    git --version
                    mvn -version
                '''
                powershell 'Get-Date'
            }
        }
    }
}
