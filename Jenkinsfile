pipeline {
    agent {
        label 'linux'
    }

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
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

        stage('Branch Context') {
            steps {
                echo "BRANCH_NAME=${env.BRANCH_NAME ?: 'not-multibranch'}"
                echo "CHANGE_ID=${env.CHANGE_ID ?: 'not-a-change-request'}"
                echo "CHANGE_TARGET=${env.CHANGE_TARGET ?: 'n/a'}"
                echo "TAG_NAME=${env.TAG_NAME ?: 'n/a'}"
            }
        }

        stage('Tool Check') {
            steps {
                sh 'java -version && mvn -version'
            }
        }

        stage('Build and Test') {
            steps {
                dir(env.APP_DIR) {
                    sh 'mvn -B -ntp clean verify'
                }
            }
        }

        stage('PR Gate') {
            when {
                changeRequest()
            }
            steps {
                echo '当前是 MR/PR：只做构建和测试，不访问发布凭据，不部署环境。'
            }
        }

        stage('Mainline Handoff') {
            when {
                anyOf {
                    branch 'main'
                    branch 'devsecops'
                }
            }
            steps {
                echo '主干构建通过，可以进入 Nexus/Harbor 发布或下游部署流水线。'
            }
        }

        stage('Tag Handoff') {
            when {
                buildingTag()
            }
            steps {
                echo "Tag ${env.TAG_NAME} 构建通过，可进入 Release 制品流程。"
            }
        }
    }

    post {
        always {
            junit allowEmptyResults: true,
                  testResults: "${env.APP_DIR}/target/surefire-reports/TEST-*.xml"
            archiveArtifacts artifacts: "${env.APP_DIR}/target/*.jar",
                             allowEmptyArchive: true,
                             fingerprint: true
        }
    }
}
