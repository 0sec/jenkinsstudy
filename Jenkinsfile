pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
    }

    parameters {
        string(name: 'IMAGE_TAG', defaultValue: '', description: '留空时使用 BUILD_NUMBER-提交短 SHA')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/sample-app'
        MANIFEST_DIR = 'k8s/learning-lab/11-devops/sample-app'
        HARBOR_REGISTRY = 'harbor.devsecops.test'
        HARBOR_PROJECT = 'devsecops'
        IMAGE_NAME = 'learning-web'
        HARBOR_CREDENTIALS_ID = 'harbor-robot'
        KUBECONFIG_CREDENTIALS_ID = 'kubeconfig-learning-lab'
        K8S_NAMESPACE = 'namespace-k8s-lab'
        DEPLOYMENT_NAME = 'sample-app-web'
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
                }
            }
        }

        stage('Build and Push Image') {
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
                        printf '%s' "$HARBOR_PASSWORD" | docker login "$HARBOR_REGISTRY" \
                            --username "$HARBOR_USER" \
                            --password-stdin
                        docker build --pull=false \
                            --file "$APP_DIR/Dockerfile" \
                            --tag "$IMAGE_REF" \
                            "$APP_DIR"
                        docker push "$IMAGE_REF"
                    '''
                }
            }
        }

        stage('Deploy and Verify') {
            steps {
                withKubeConfig([
                    credentialsId: env.KUBECONFIG_CREDENTIALS_ID,
                    namespace: env.K8S_NAMESPACE
                ]) {
                    sh '''
                        set -eu
                        command -v kubectl >/dev/null

                        rendered_dir="$(mktemp -d)"
                        trap 'rm -rf "$rendered_dir"' EXIT
                        cp "$MANIFEST_DIR/service.yaml" "$rendered_dir/service.yaml"
                        cp "$MANIFEST_DIR/kustomization.yaml" "$rendered_dir/kustomization.yaml"
                        sed -E "s#^([[:space:]]*image:[[:space:]]*).*$#\\1${IMAGE_REF}#" \
                            "$MANIFEST_DIR/deployment.yaml" > "$rendered_dir/deployment.yaml"

                        kubectl kustomize "$rendered_dir" > rendered.yaml
                        kubectl apply --dry-run=server -f rendered.yaml
                        kubectl apply -f rendered.yaml

                        if ! kubectl rollout status \
                            "deployment/$DEPLOYMENT_NAME" \
                            --namespace "$K8S_NAMESPACE" \
                            --timeout=180s; then
                            kubectl describe "deployment/$DEPLOYMENT_NAME" \
                                --namespace "$K8S_NAMESPACE" || true
                            kubectl get pods \
                                --namespace "$K8S_NAMESPACE" \
                                --selector="app.kubernetes.io/name=sample-app-web" \
                                --output=wide || true
                            kubectl logs \
                                --namespace "$K8S_NAMESPACE" \
                                --selector="app.kubernetes.io/name=sample-app-web" \
                                --all-containers=true || true
                            exit 1
                        fi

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
            sh 'command -v docker >/dev/null 2>&1 && docker logout "$HARBOR_REGISTRY" >/dev/null 2>&1 || true'
        }
    }
}
