pipeline {
    agent none
    stages {
        stage('Build Node') {
            agent {
                label 'linux'
            }
            steps {
                sh 'mkdir -p output && echo artifact > output/demo.txt'
                stash name: 'demo-artifact', includes: 'output/demo.txt'
            }
        }
        stage('Deploy Node') {
            agent {
                label 'deploy'
            }
            steps {
                unstash 'demo-artifact'
                sh 'cat output/demo.txt'
            }
        }
    }
}
