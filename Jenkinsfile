pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 15, unit: 'MINUTES')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/java-app'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Preflight') {
            steps {
                sh '''
                    set -eu
                    test -f "$APP_DIR/pom.xml"
                    command -v java >/dev/null
                    command -v mvn >/dev/null
                    java -version
                    mvn -version
                '''
            }
        }

        stage('Build and Test') {
            steps {
                dir(env.APP_DIR) {
                    sh 'mvn -B -ntp clean verify'
                }
            }
        }
    }

    post {
        always {
            junit allowEmptyResults: false,
                  testResults: "${env.APP_DIR}/target/surefire-reports/TEST-*.xml"
            archiveArtifacts artifacts: "${env.APP_DIR}/target/*.jar",
                             allowEmptyArchive: true,
                             fingerprint: true
        }
    }
}
