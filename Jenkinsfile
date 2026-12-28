pipeline {
    agent none
    stages {
        stage('Linux Agent') {
            agent {
                label 'linux'
            }
            steps {
                sh 'uname -a'
            }
        }
        stage('Windows Agent') {
            agent {
                label 'windows'
            }
            steps {
                bat 'ver'
            }
        }
    }
}
