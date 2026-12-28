pipeline {
    agent any
    parameters {
        choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '部署环境')
        booleanParam(name: 'RUN_SCAN', defaultValue: true, description: '执行安全扫描')
        string(name: 'IMAGE_TAG', defaultValue: '', description: '镜像标签，留空使用 BUILD_NUMBER')
    }
    stages {
        stage('Show Parameters') {
            steps {
                echo "环境：${params.DEPLOY_ENV}"
                echo "安全扫描：${params.RUN_SCAN}"
                echo "镜像标签：${params.IMAGE_TAG ?: env.BUILD_NUMBER}"
            }
        }
    }
}
