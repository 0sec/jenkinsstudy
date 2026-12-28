pipeline {
    agent {
        label 'linux-docker'
    }
    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 60, unit: 'MINUTES')
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '30', artifactNumToKeepStr: '10'))
    }
    parameters {
        choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '部署环境')
        booleanParam(name: 'RUN_SECURITY_SCAN', defaultValue: true, description: '执行安全扫描')
    }
    environment {
        APP_NAME = 'payment-api'
        IMAGE_REPO = 'harbor.devsecops.test/devsecops/payment-api'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }
    stages {
        stage('Checkout') {
            steps {
                deleteDir();
                checkout scm
            }
        }
        stage('Build') {
            steps {
                sh 'mvn -B clean package -DskipTests'
            }
        }
        stage('Test') {
            steps {
                sh 'mvn -B test'
            }
            post {
                always {
                    junit testResults: '**/target/surefire-reports/*.xml', allowEmptyResults: true
                }
            }
        }
        stage('Security Scan') {
            when {
                expression {
                    return params.RUN_SECURITY_SCAN
                }
            }
            steps {
                sh 'trivy fs --scanners vuln,misconfig,secret --severity HIGH,CRITICAL --exit-code 1 --no-progress .'
            }
        }
        stage('Package Evidence') {
            steps {
                archiveArtifacts artifacts: '**/target/*.jar', allowEmptyArchive: true, fingerprint: true
            }
        }
        stage('Production Approval') {
            when {
                expression {
                    return params.DEPLOY_ENV == 'prod'
                }
            }
            input {
                message '确认发布生产环境？'
                ok '确认发布'
                submitter 'release-manager'
            }
            steps {
                echo '生产审批已通过。'
            }
        }
    }
    post {
        always {
            echo "流水线状态：${currentBuild.currentResult}"
        }
        cleanup {
            cleanWs()
        }
    }
}
