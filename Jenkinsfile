pipeline {
    agent any

    tools {
        // These names must exist under Jenkins -> Manage Jenkins -> Tools.
        maven 'Maven 3.9.2'
    }

    options {
        skipStagesAfterUnstable()
        disableConcurrentBuilds()
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        HARBOR_REGISTRY = 'harbor.devsecops.test'
        HARBOR_PROJECT = 'devsecops'
        IMAGE_NAME = 'my-app'
        K8S_NAMESPACE = 'namespace-k8s-lab'
        K8S_MANIFEST = 'k8s/java-app-job.yaml'

        // Jenkins credentials that must be created before the first run.
        HARBOR_CREDENTIALS_ID = 'harbor-robot'
        KUBECONFIG_CREDENTIALS_ID = 'kubeconfig-learning-lab'
    }

    stages {
        stage('Build and Test') {
            steps {
                sh 'mvn -B -ntp clean verify'
            }
            post {
                always {
                    junit allowEmptyResults: false,
                          testResults: 'target/surefire-reports/TEST-*.xml'
                    archiveArtifacts artifacts: 'target/*.jar',
                                     fingerprint: true
                }
            }
        }

        stage('Prepare Image') {
            steps {
                script {
                    def commit = env.GIT_COMMIT ?: 'manual'
                    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${commit.take(12)}"
                    env.IMAGE_REF = "${env.HARBOR_REGISTRY}/${env.HARBOR_PROJECT}/${env.IMAGE_NAME}:${env.IMAGE_TAG}"
                    env.K8S_JOB_NAME = "java-app-${env.BUILD_NUMBER}"
                    echo "Image: ${env.IMAGE_REF}"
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
                        docker build --pull=false --tag "$IMAGE_REF" .
                        docker push "$IMAGE_REF"
                        docker logout "$HARBOR_REGISTRY" || true
                    '''
                }
            }
        }

        stage('Deploy Kubernetes Job') {
            steps {
                withKubeConfig([
                    credentialsId: env.KUBECONFIG_CREDENTIALS_ID,
                    namespace: env.K8S_NAMESPACE
                ]) {
                    sh '''
                        set -eu

                        command -v kubectl
                        kubectl version --client=true
                        test -f "$K8S_MANIFEST"
                        test -n "$IMAGE_REF"
                        test -n "$K8S_JOB_NAME"

                        sed \
                            -e "s|__JOB_NAME__|$K8S_JOB_NAME|g" \
                            -e "s|__K8S_NAMESPACE__|$K8S_NAMESPACE|g" \
                            -e "s|__IMAGE_REF__|$IMAGE_REF|g" \
                            "$K8S_MANIFEST" > rendered-job.yaml

                        kubectl apply --dry-run=server -f rendered-job.yaml
                        kubectl apply -f rendered-job.yaml

                        if ! kubectl wait \
                            --namespace "$K8S_NAMESPACE" \
                            --for=condition=complete \
                            "job/$K8S_JOB_NAME" \
                            --timeout=180s; then
                            kubectl describe job "$K8S_JOB_NAME" \
                                --namespace "$K8S_NAMESPACE" || true
                            kubectl get pods \
                                --namespace "$K8S_NAMESPACE" \
                                --selector="job-name=$K8S_JOB_NAME" \
                                --output=wide || true
                            kubectl logs \
                                --namespace "$K8S_NAMESPACE" \
                                "job/$K8S_JOB_NAME" || true
                            exit 1
                        fi

                        kubectl logs \
                            --namespace "$K8S_NAMESPACE" \
                            "job/$K8S_JOB_NAME"
                    '''
                }
            }
        }
    }
}
