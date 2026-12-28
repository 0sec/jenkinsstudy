pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
    }

    parameters {
        string(name: 'IMAGE_TAG', defaultValue: '', description: '留空时使用 BUILD_NUMBER-提交短 SHA')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/sample-app'
        HARBOR_REGISTRY = 'harbor.devsecops.test'
        HARBOR_PROJECT = 'devsecops'
        IMAGE_NAME = 'learning-web'
        HARBOR_CREDENTIALS_ID = 'harbor-robot'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Prepare Image Reference') {
            steps {
                script {
                    def commit = sh(returnStdout: true, script: 'git rev-parse --short=12 HEAD').trim()
                    def requestedTag = params.IMAGE_TAG?.trim()
                    def imageTag = requestedTag ?: "${env.BUILD_NUMBER}-${commit}"
                    if (!(imageTag ==~ /^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$/)) {
                        error('IMAGE_TAG 格式不合法。')
                    }
                    env.IMAGE_TAG = imageTag
                    env.IMAGE_REF = "${env.HARBOR_REGISTRY}/${env.HARBOR_PROJECT}/${env.IMAGE_NAME}:${imageTag}"
                    echo "Image: ${env.IMAGE_REF}"
                }
            }
        }

        stage('Build and Push') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: env.HARBOR_CREDENTIALS_ID,
                        usernameVariable: 'HARBOR_USER',
                        passwordVariable: 'HARBOR_PASSWORD'
                    )
                ]) {
                    sh '''
                        set -eu
                        test -f "$APP_DIR/Dockerfile"
                        command -v docker >/dev/null

                        printf '%s' "$HARBOR_PASSWORD" | docker login "$HARBOR_REGISTRY" \
                            --username "$HARBOR_USER" \
                            --password-stdin

                        # 构建上下文是 sample-app，而不是仓库根目录。
                        docker build --pull=false \
                            --file "$APP_DIR/Dockerfile" \
                            --tag "$IMAGE_REF" \
                            "$APP_DIR"
                        docker image inspect "$IMAGE_REF" >/dev/null
                        docker push "$IMAGE_REF"
                    '''
                }
            }
        }
    }

    post {
        always {
            sh 'command -v docker >/dev/null 2>&1 && docker logout "$HARBOR_REGISTRY" >/dev/null 2>&1 || true'
        }
    }
}
