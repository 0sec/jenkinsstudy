pipeline {
    agent {
        label 'kubernetes-cli'
    }
    options {
        timestamps()
        timeout(time: 45, unit: 'MINUTES')
        disableConcurrentBuilds()
    }
    parameters {
        choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '发布环境')
        string(name: 'IMAGE_REF', defaultValue: 'harbor.devsecops.test/devsecops/learning-web:latest', description: '待发布镜像')
    }
    environment {
        APP_NAME = 'learning-web'
        K8S_NAMESPACE = 'devsecops-ci'
    }
    stages {
        stage('Validate') {
            steps {
                sh 'kubectl config current-context && kubectl get namespace "$K8S_NAMESPACE"'
            }
        }
        stage('Deploy Dev') {
            when {
                expression {
                    return params.DEPLOY_ENV == 'dev'
                }
            }
            steps {
                sh 'kubectl -n "$K8S_NAMESPACE" set image deployment/"$APP_NAME" "$APP_NAME"="$IMAGE_REF" --record=false'
            }
        }
        stage('Deploy Test') {
            when {
                expression {
                    return params.DEPLOY_ENV == 'test'
                }
            }
            steps {
                sh 'kubectl -n "$K8S_NAMESPACE" set image deployment/"$APP_NAME" "$APP_NAME"="$IMAGE_REF" --record=false'
            }
        }
        stage('Production Approval') {
            when {
                expression {
                    return params.DEPLOY_ENV == 'prod'
                }
            }
            input {
                message '请确认生产发布已完成变更评审并具备回滚方案'
                ok '批准生产发布'
                submitter 'release-manager'
            }
            steps {
                echo '生产发布审批通过。'
            }
        }
        stage('Deploy Prod') {
            when {
                expression {
                    return params.DEPLOY_ENV == 'prod'
                }
            }
            steps {
                sh 'kubectl -n "$K8S_NAMESPACE" set image deployment/"$APP_NAME" "$APP_NAME"="$IMAGE_REF" --record=false'
            }
        }
        stage('Rollout Verify') {
            steps {
                sh 'kubectl -n "$K8S_NAMESPACE" rollout status deployment/"$APP_NAME" --timeout=180s'
            }
        }
    }
    post {
        failure {
            sh 'kubectl -n "$K8S_NAMESPACE" get pods -o wide || true'
            sh 'kubectl -n "$K8S_NAMESPACE" get events --sort-by=.lastTimestamp | tail -n 30 || true'
        }
    }
}
