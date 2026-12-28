pipeline {
    agent any
    parameters {
        choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '环境')
    }
    stages {
        stage('Always') {
            steps {
                echo '始终执行'
            }
        }
        stage('Test Deploy') {
            when {
                anyOf {
                    expression {
                        params.DEPLOY_ENV == 'dev'
                    }
                    expression {
                        params.DEPLOY_ENV == 'test'
                    }
                }
            }
            steps {
                echo "部署 ${params.DEPLOY_ENV}"
            }
        }
        stage('Production Only') {
            when {
                expression {
                    params.DEPLOY_ENV == 'prod'
                }
            }
            steps {
                echo '生产阶段需要审批模块配合。'
            }
        }
    }
}
