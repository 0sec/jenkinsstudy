pipeline {
    agent {
        label 'kubernetes-cli'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 25, unit: 'MINUTES')
    }

    parameters {
        string(name: 'IMAGE_REF', defaultValue: 'harbor.devsecops.test/devsecops/learning-web:health-demo', description: '要部署的不可变 tag 或 digest')
        string(name: 'HEALTH_PATH', defaultValue: '/', description: '通过 Service 检查的 HTTP 路径')
        string(name: 'NOTIFY_EMAIL', defaultValue: '', description: '可选：email-ext 收件人，留空则只输出通知事件')
    }

    environment {
        KUBECONFIG_CREDENTIALS_ID = 'kubeconfig-test'
        K8S_NAMESPACE = 'namespace-k8s-lab'
        DEPLOYMENT_NAME = 'sample-app-web'
        CONTAINER_NAME = 'web'
        SERVICE_NAME = 'sample-app-web'
        SERVICE_PORT = '80'
    }

    stages {
        stage('Validate Inputs') {
            steps {
                script {
                    if (!params.IMAGE_REF?.trim() || params.IMAGE_REF.contains('latest')) {
                        error('IMAGE_REF 不能为空，也不允许使用 latest。')
                    }
                    if (!(params.HEALTH_PATH ==~ /^\/[A-Za-z0-9._~:\/??#\-]*$/)) {
                        error('HEALTH_PATH 必须是相对 HTTP 路径。')
                    }
                }
            }
        }

        stage('Deploy and Rollout') {
            steps {
                withKubeConfig([
                    credentialsId: env.KUBECONFIG_CREDENTIALS_ID,
                    namespace: env.K8S_NAMESPACE
                ]) {
                    sh '''
                        set -eu
                        kubectl get deployment "$DEPLOYMENT_NAME" --namespace "$K8S_NAMESPACE" >/dev/null
                        kubectl set image "deployment/$DEPLOYMENT_NAME" \
                            "$CONTAINER_NAME=$IMAGE_REF" \
                            --namespace "$K8S_NAMESPACE"
                        kubectl rollout status "deployment/$DEPLOYMENT_NAME" \
                            --namespace "$K8S_NAMESPACE" --timeout=180s
                    '''
                }
            }
        }

        stage('Service Health Check') {
            steps {
                withKubeConfig([
                    credentialsId: env.KUBECONFIG_CREDENTIALS_ID,
                    namespace: env.K8S_NAMESPACE
                ]) {
                    sh '''
                        set -eu
                        command -v curl >/dev/null
                        local_port=18080
                        kubectl port-forward \
                            "service/$SERVICE_NAME" \
                            "$local_port:$SERVICE_PORT" \
                            --namespace "$K8S_NAMESPACE" \
                            > port-forward.log 2>&1 &
                        port_forward_pid=$!
                        trap 'kill "$port_forward_pid" >/dev/null 2>&1 || true' EXIT

                        ready=false
                        for attempt in $(seq 1 20); do
                            if curl --fail --silent --show-error \
                                "http://127.0.0.1:${local_port}${HEALTH_PATH}" \
                                > health-response.txt; then
                                ready=true
                                break
                            fi
                            sleep 2
                        done

                        if [ "$ready" != true ]; then
                            cat port-forward.log || true
                            kubectl get endpointslice \
                                --namespace "$K8S_NAMESPACE" \
                                -l "kubernetes.io/service-name=$SERVICE_NAME" || true
                            exit 1
                        fi

                        test -s health-response.txt
                        echo 'HTTP health check passed.'
                    '''
                }
            }
        }

        stage('Publish Deployment Evidence') {
            steps {
                withKubeConfig([
                    credentialsId: env.KUBECONFIG_CREDENTIALS_ID,
                    namespace: env.K8S_NAMESPACE
                ]) {
                    sh '''
                        set -eu
                        kubectl get deployment,pods,service \
                            --namespace "$K8S_NAMESPACE" \
                            --selector="app.kubernetes.io/name=sample-app-web" \
                            -o wide > deployment-state.txt
                        kubectl get events --namespace "$K8S_NAMESPACE" \
                            --sort-by=.lastTimestamp | tail -n 80 > deployment-events.txt || true
                    '''
                }
                archiveArtifacts artifacts: 'health-response.txt,port-forward.log,deployment-state.txt,deployment-events.txt',
                                 allowEmptyArchive: true,
                                 fingerprint: true
            }
        }
    }

    post {
        success {
            script {
                echo "通知：健康检查成功，${env.JOB_NAME} #${env.BUILD_NUMBER}，${params.IMAGE_REF}"
                if (params.NOTIFY_EMAIL?.trim()) {
                    emailext(
                        to: params.NOTIFY_EMAIL,
                        subject: "SUCCESS ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                        body: "健康检查通过。构建地址：${env.BUILD_URL ?: 'n/a'}\n镜像：${params.IMAGE_REF}"
                    )
                }
            }
        }
        failure {
            script {
                echo "通知：健康检查失败，${env.JOB_NAME} #${env.BUILD_NUMBER}，请查看归档证据和 Pod Events。"
                if (params.NOTIFY_EMAIL?.trim()) {
                    emailext(
                        to: params.NOTIFY_EMAIL,
                        subject: "FAILURE ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                        body: "健康检查失败。构建地址：${env.BUILD_URL ?: 'n/a'}\n镜像：${params.IMAGE_REF}"
                    )
                }
            }
        }
        always {
            echo "最终构建状态：${currentBuild.currentResult}"
        }
    }
}
