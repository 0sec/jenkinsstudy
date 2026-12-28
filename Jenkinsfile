pipeline {
    agent any
    stages {
        stage('Parallel Checks') {
            failFast true
            parallel {
                stage('SAST') {
                    steps {
                        echo 'SAST 扫描'
                    }
                }
                stage('SCA') {
                    steps {
                        echo '依赖漏洞扫描'
                    }
                }
                stage('Secret Scan') {
                    steps {
                        echo '敏感信息扫描'
                    }
                }
            }
        }
    }
}
