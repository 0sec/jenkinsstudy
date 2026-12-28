pipeline {
    agent {
        label 'kubernetes-cli'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 20, unit: 'MINUTES')
    }

    parameters {
        string(
            name: 'IMAGE_REF',
            defaultValue: 'harbor.devsecops.test/devsecops/learning-web:rollback-demo',
            description: '待发布镜像；教学时可以故意填写不存在的镜像触发失败'
        )
        booleanParam(
            name: 'AUTO_ROLLBACK',
            defaultValue: true,
            description: 'rollout 失败后是否自动执行 kubectl rollout undo'
        )
    }

    environment {
        KUBECONFIG_CREDENTIALS_ID = 'kubeconfig-test'
        K8S_NAMESPACE = 'namespace-k8s-lab'
        DEPLOYMENT_NAME = 'sample-app-web'
        CONTAINER_NAME = 'web'
    }

    stages {
        stage('Preflight') {
            steps {
                script {
                    if (!params.IMAGE_REF?.trim() || params.IMAGE_REF.contains('latest')) {
                        error('IMAGE_REF 不能为空，也不允许使用 latest。')
                    }
                }
            }
        }

        stage('Deploy Candidate') {
            steps {
                script {
                    def autoRollback = params.AUTO_ROLLBACK
                    withKubeConfig([
                        credentialsId: env.KUBECONFIG_CREDENTIALS_ID,
                        namespace: env.K8S_NAMESPACE
                    ]) {
                        try {
                            sh '''
                                set -eu
                                kubectl get deployment "$DEPLOYMENT_NAME" --namespace "$K8S_NAMESPACE" >/dev/null
                                kubectl get deployment "$DEPLOYMENT_NAME" \
                                    --namespace "$K8S_NAMESPACE" \
                                    -o jsonpath='{.spec.template.spec.containers[?(@.name=="web")].image}' \
                                    > previous-image.txt
                                echo "Previous image: $(cat previous-image.txt)"

                                kubectl set image \
                                    "deployment/$DEPLOYMENT_NAME" \
                                    "$CONTAINER_NAME=$IMAGE_REF" \
                                    --namespace "$K8S_NAMESPACE"
                                kubectl annotate deployment "$DEPLOYMENT_NAME" \
                                    --namespace "$K8S_NAMESPACE" \
                                    "kubernetes.io/change-cause=Jenkins build ${BUILD_NUMBER}: ${IMAGE_REF}" \
                                    --overwrite

                                kubectl rollout status \
                                    "deployment/$DEPLOYMENT_NAME" \
                                    --namespace "$K8S_NAMESPACE" \
                                    --timeout=120s
                            '''
                        } catch (failure) {
                            echo "Candidate rollout failed: ${failure}"
                            sh '''
                                kubectl describe deployment "$DEPLOYMENT_NAME" --namespace "$K8S_NAMESPACE" || true
                                kubectl get pods --namespace "$K8S_NAMESPACE" \
                                    --selector="app.kubernetes.io/name=sample-app-web" --output=wide || true
                                kubectl get events --namespace "$K8S_NAMESPACE" \
                                    --sort-by=.lastTimestamp | tail -n 60 || true
                                kubectl logs --namespace "$K8S_NAMESPACE" \
                                    --selector="app.kubernetes.io/name=sample-app-web" \
                                    --all-containers=true || true
                            '''

                            if (autoRollback) {
                                echo '开始自动回滚到上一个 Deployment revision。'
                                sh '''
                                    set -eu
                                    kubectl rollout undo \
                                        "deployment/$DEPLOYMENT_NAME" \
                                        --namespace "$K8S_NAMESPACE"
                                    kubectl rollout status \
                                        "deployment/$DEPLOYMENT_NAME" \
                                        --namespace "$K8S_NAMESPACE" \
                                        --timeout=120s
                                '''
                                echo '自动回滚完成，但本次构建仍标记为失败，需要人工复盘。'
                            } else {
                                echo 'AUTO_ROLLBACK=false：保留失败版本，等待人工处理。'
                            }
                            throw failure
                        }
                    }
                }
            }
        }

        stage('Verify Stable State') {
            steps {
                withKubeConfig([
                    credentialsId: env.KUBECONFIG_CREDENTIALS_ID,
                    namespace: env.K8S_NAMESPACE
                ]) {
                    sh '''
                        set -eu
                        kubectl rollout history "deployment/$DEPLOYMENT_NAME" --namespace "$K8S_NAMESPACE"
                        kubectl get deployment,pods,service \
                            --namespace "$K8S_NAMESPACE" \
                            --selector="app.kubernetes.io/name=sample-app-web"
                    '''
                }
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'previous-image.txt', allowEmptyArchive: true, fingerprint: true
        }
    }
}
