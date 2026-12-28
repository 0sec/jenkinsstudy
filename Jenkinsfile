pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 15, unit: 'MINUTES')
    }

    parameters {
        string(name: 'IMAGE_TAG', defaultValue: '', description: '演示 params 和环境变量的差异')
        choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '演示 choice 参数')
        booleanParam(name: 'SHOW_CREDENTIAL_SCOPE', defaultValue: false, description: '创建 example-api-token 后再打开')
    }

    environment {
        APP_NAME = 'jenkins-variable-lab'
        STATIC_ENV = 'defined-by-environment-block'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Built-in Pipeline Variables') {
            steps {
                script {
                    def names = [
                        'BUILD_NUMBER', 'BUILD_ID', 'BUILD_TAG', 'BUILD_URL',
                        'JOB_NAME', 'JOB_BASE_NAME', 'JOB_URL', 'RUN_DISPLAY_URL',
                        'NODE_NAME', 'NODE_LABELS', 'EXECUTOR_NUMBER',
                        'WORKSPACE', 'WORKSPACE_TMP', 'JENKINS_URL'
                    ]
                    names.each { name ->
                        echo "${name}=${env[name] ?: '<empty-or-plugin-dependent>'}"
                    }
                }
            }
        }

        stage('Parameters and Derived Variables') {
            steps {
                script {
                    def requestedTag = params.IMAGE_TAG?.trim()
                    env.EFFECTIVE_TAG = requestedTag ?: "${env.BUILD_NUMBER}-manual"
                    env.EFFECTIVE_SCOPE = params.DEPLOY_ENV
                    currentBuild.displayName = "#${env.BUILD_NUMBER} ${env.EFFECTIVE_SCOPE} ${env.EFFECTIVE_TAG}"
                    currentBuild.description = "app=${env.APP_NAME}; branch=${env.BRANCH_NAME ?: 'n/a'}"

                    echo "params.IMAGE_TAG=${params.IMAGE_TAG ?: '<empty>'}"
                    echo "params.DEPLOY_ENV=${params.DEPLOY_ENV}"
                    echo "params.SHOW_CREDENTIAL_SCOPE=${params.SHOW_CREDENTIAL_SCOPE}"
                    echo "env.EFFECTIVE_TAG=${env.EFFECTIVE_TAG}"
                    echo "env.EFFECTIVE_SCOPE=${env.EFFECTIVE_SCOPE}"
                }
            }
        }

        stage('SCM and Multibranch Variables') {
            steps {
                script {
                    def names = [
                        'GIT_COMMIT', 'GIT_BRANCH', 'GIT_URL',
                        'GIT_PREVIOUS_COMMIT', 'GIT_PREVIOUS_SUCCESSFUL_COMMIT',
                        'BRANCH_NAME', 'CHANGE_ID', 'CHANGE_TARGET', 'CHANGE_BRANCH',
                        'CHANGE_URL', 'CHANGE_TITLE', 'CHANGE_AUTHOR',
                        'CHANGE_AUTHOR_DISPLAY_NAME', 'TAG_NAME', 'TAG_TIMESTAMP'
                    ]
                    names.each { name ->
                        echo "${name}=${env[name] ?: '<empty-or-plugin-dependent>'}"
                    }
                }
            }
        }

        stage('Workspace and Shell Variables') {
            steps {
                script {
                    def temporaryDirectory = pwd(tmp: true)
                    echo "pwd()=${pwd()}"
                    echo "pwd(tmp: true)=${temporaryDirectory}"
                    echo "env.WORKSPACE=${env.WORKSPACE}"
                    echo "env.STATIC_ENV=${env.STATIC_ENV}"
                }
                script {
                    if (isUnix()) {
                        sh '''
                            set -eu
                            printf 'shell BUILD_NUMBER=%s\\n' "$BUILD_NUMBER"
                            printf 'shell EFFECTIVE_TAG=%s\\n' "$EFFECTIVE_TAG"
                        '''
                    } else {
                        powershell '''
                            Write-Output "powershell BUILD_NUMBER=$env:BUILD_NUMBER"
                            Write-Output "powershell EFFECTIVE_TAG=$env:EFFECTIVE_TAG"
                        '''
                    }
                }
            }
        }

        stage('Credentials Scope') {
            when {
                expression { return params.SHOW_CREDENTIAL_SCOPE }
            }
            steps {
                withCredentials([
                    string(credentialsId: 'example-api-token', variable: 'API_TOKEN')
                ]) {
                    sh '''
                        set -eu
                        test -n "$API_TOKEN"
                        echo 'API_TOKEN 已绑定；本实验不打印 Secret 值。'
                    '''
                }
            }
        }

        stage('Current Build State') {
            steps {
                script {
                    echo "currentBuild.currentResult=${currentBuild.currentResult}"
                    echo "currentBuild.result=${currentBuild.result ?: '<null-until-finished>'}"
                    echo "currentBuild.number=${currentBuild.number}"
                    echo "currentBuild.displayName=${currentBuild.displayName}"
                    echo "currentBuild.description=${currentBuild.description}"
                    echo "currentBuild.duration=${currentBuild.duration}"
                    echo "currentBuild.durationString=${currentBuild.durationString}"
                    echo "previousBuild=${currentBuild.previousBuild?.number ?: '<none>'}"
                    echo "previousSuccessfulBuild=${currentBuild.previousSuccessfulBuild?.number ?: '<none>'}"
                }
            }
        }
    }

    post {
        always {
            echo "post.currentResult=${currentBuild.currentResult}"
            echo "post.BUILD_TAG=${env.BUILD_TAG}"
        }
    }
}
