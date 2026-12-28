pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 25, unit: 'MINUTES')
    }

    parameters {
        string(name: 'GIT_REF', defaultValue: 'devsecops', description: 'GitOps 回写目标分支')
        string(name: 'IMAGE_TAG', defaultValue: '', description: '留空时使用 BUILD_NUMBER-提交短 SHA')
        booleanParam(name: 'PUSH_GITOPS', defaultValue: true, description: '是否提交并推送 GitOps 清单')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/sample-app'
        GITOPS_FILE = 'k8s/learning-lab/11-devops/sample-app/deployment.yaml'
        HARBOR_REGISTRY = 'harbor.devsecops.test'
        HARBOR_PROJECT = 'devsecops'
        IMAGE_NAME = 'learning-web'
        HARBOR_CA_CERT = '/usr/local/share/ca-certificates/devsecops-caddy-root.crt'
        HARBOR_CREDENTIALS_ID = 'harbor-robot'
        GITLAB_CREDENTIALS_ID = 'gitlab-https'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Prepare Image') {
            steps {
                script {
                    env.TARGET_GIT_REF = params.GIT_REF?.trim()
                    def commit = sh(returnStdout: true, script: 'git rev-parse --short=12 HEAD').trim()
                    def requestedTag = params.IMAGE_TAG?.trim()
                    def imageTag = requestedTag ?: "${env.BUILD_NUMBER}-${commit}"
                    if (!env.TARGET_GIT_REF || !(env.TARGET_GIT_REF ==~ /^[A-Za-z0-9][A-Za-z0-9._\/-]*$/)) {
                        error('GIT_REF 格式不合法。')
                    }
                    if (!(imageTag ==~ /^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$/)) {
                        error('IMAGE_TAG 格式不合法。')
                    }
                    env.IMAGE_TAG = imageTag
                    env.IMAGE_REF = "${env.HARBOR_REGISTRY}/${env.HARBOR_PROJECT}/${env.IMAGE_NAME}:${imageTag}"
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

        stage('Resolve Digest') {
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
                        headers_file="$(mktemp)"
                        trap 'rm -f "$headers_file"' EXIT
                        curl --fail --silent --show-error \
                            --cacert "$HARBOR_CA_CERT" \
                            --user "$HARBOR_USER:$HARBOR_PASSWORD" \
                            --request HEAD \
                            --dump-header "$headers_file" \
                            "https://${HARBOR_REGISTRY}/v2/${HARBOR_PROJECT}/${IMAGE_NAME}/manifests/${IMAGE_TAG}" \
                            --header 'Accept: application/vnd.docker.distribution.manifest.v2+json'
                        digest="$(awk 'BEGIN { IGNORECASE=1 } tolower($1) == "docker-content-digest:" { sub(/\r$/, "", $2); print $2 }' "$headers_file" | tail -n 1)"
                        case "$digest" in sha256:*) ;; *) echo "无效 digest: $digest" >&2; exit 1 ;; esac
                        printf '%s/%s/%s@%s\n' "$HARBOR_REGISTRY" "$HARBOR_PROJECT" "$IMAGE_NAME" "$digest" > .image-reference
                        echo "$(cat .image-reference)"
                    '''
                }
            }
        }

        stage('Validate GitOps') {
            steps {
                sh '''
                    set -eu
                    test -f "$GITOPS_FILE"
                    image_reference="$(cat .image-reference)"
                    rendered_file="$(mktemp)"
                    trap 'rm -f "$rendered_file"' EXIT
                    sed -E "s#^([[:space:]]*image:[[:space:]]*).*$#\\1${image_reference}#" \
                        "$GITOPS_FILE" > "$rendered_file"
                    grep -F "$image_reference" "$rendered_file" >/dev/null
                    echo 'GitOps Deployment 已渲染为不可变 digest。'
                '''
            }
        }

        stage('Commit GitOps') {
            when {
                expression {
                    return params.PUSH_GITOPS
                }
            }
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: env.GITLAB_CREDENTIALS_ID,
                        usernameVariable: 'GIT_USER',
                        passwordVariable: 'GIT_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu
                        image_reference="$(cat .image-reference)"
                        sed -E -i "s#^([[:space:]]*image:[[:space:]]*).*$#\\1${image_reference}#" "$GITOPS_FILE"
                        git config user.name 'jenkins-devsecops'
                        git config user.email 'jenkins-devsecops@example.com'
                        git add "$GITOPS_FILE"
                        if git diff --cached --quiet; then
                            echo 'GitOps 清单已经是该 digest。'
                            exit 0
                        fi
                        git commit -m "ci: update ${IMAGE_NAME} to ${IMAGE_TAG} digest"
                        auth="$(printf '%s:%s' "$GIT_USER" "$GIT_TOKEN" | base64 | tr -d '\\n')"
                        git -c "http.extraheader=Authorization: Basic $auth" \
                            push origin "HEAD:refs/heads/${TARGET_GIT_REF}"
                    '''
                }
            }
        }

        stage('Argo CD Handoff') {
            steps {
                echo 'Jenkins 已完成 GitOps 提交；Argo CD 负责后续同步和健康检查。'
            }
        }
    }

    post {
        always {
            sh 'command -v docker >/dev/null 2>&1 && docker logout "$HARBOR_REGISTRY" >/dev/null 2>&1 || true'
            archiveArtifacts artifacts: '.image-reference', allowEmptyArchive: true, fingerprint: true
        }
    }
}
