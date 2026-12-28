pipeline {
    agent {
        label 'linux-docker'
    }
    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
    }
    parameters {
        booleanParam(name: 'PUSH_GITOPS', defaultValue: false, description: '更新 GitOps 仓库并触发 Argo CD 同步')
    }
    environment {
        GITOPS_FILE = 'k8s/learning-lab/11-devops/sample-app/deployment.yaml'
        IMAGE_REPOSITORY = 'harbor.devsecops.test/devsecops/learning-web'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }
    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }
        stage('Build and Scan') {
            steps {
                sh '''
                    docker build --tag "$IMAGE_REPOSITORY:$IMAGE_TAG" .
                    trivy image --severity HIGH,CRITICAL --exit-code 1 --no-progress \
                      "$IMAGE_REPOSITORY:$IMAGE_TAG"
                '''
            }
        }
        stage('Push Image') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'harbor-robot',
                    usernameVariable: 'HARBOR_USER', passwordVariable: 'HARBOR_PASSWORD')]) {
                    sh '''
                        printf '%s' "$HARBOR_PASSWORD" | docker login harbor.devsecops.test \
                          --username "$HARBOR_USER" --password-stdin
                        docker push "$IMAGE_REPOSITORY:$IMAGE_TAG"
                    '''
                }
            }
        }
        stage('Update GitOps') {
            when {
                expression {
                    return params.PUSH_GITOPS
                }
            }
            steps {
                withCredentials([usernamePassword(credentialsId: 'gitlab-https',
                    usernameVariable: 'GIT_USER', passwordVariable: 'GIT_TOKEN')]) {
                    sh '''
                        git config user.name 'jenkins'
                        git config user.email 'jenkins@devsecops.test'
                        sed -i -E "s#(^[[:space:]]*image:[[:space:]]*).*$#\\1$IMAGE_REPOSITORY:$IMAGE_TAG#" "$GITOPS_FILE"
                        git add "$GITOPS_FILE"
                        git diff --cached --quiet || git commit -m "release: update image to $IMAGE_TAG"
                        git push "https://${GIT_USER}:${GIT_TOKEN}@${GITLAB_HOST:-gitlab.devsecops.test}/${GITOPS_PROJECT:-root/gitops}.git" HEAD:main
                    '''
                }
            }
        }
        stage('Handoff to Argo CD') {
            steps {
                echo 'GitOps 已更新；由 Argo CD 负责同步并通过 Health 状态确认发布结果。'
            }
        }
    }
}
