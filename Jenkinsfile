pipeline {
    agent any

    options {
        // Jenkinsfile 位于 jenkins/ 目录，显式 checkout 便于教学时看清工作区来源。
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
    }

    parameters {
        string(
            name: 'GIT_REF',
            defaultValue: 'devsecops',
            description: '需要回写 GitOps 清单的 Git 分支；必须与本次 SCM checkout 的分支一致'
        )
        string(
            name: 'IMAGE_TAG',
            defaultValue: '',
            description: '镜像 tag；留空时使用 BUILD_NUMBER-提交短 SHA，禁止使用 latest'
        )
        booleanParam(
            name: 'PUSH_GITOPS',
            defaultValue: true,
            description: '是否把不可变镜像 digest 写回 GitOps 清单并推送到 GitLab'
        )
    }

    environment {
        // 这些路径均相对于 Git 仓库根目录。
        APP_DIR = 'devsecops-pipeline/sample-app'
        MANIFEST_DIR = 'k8s/learning-lab/11-devops/sample-app'
        GITOPS_FILE = 'k8s/learning-lab/11-devops/sample-app/deployment.yaml'

        HARBOR_REGISTRY = 'harbor.devsecops.test'
        HARBOR_PROJECT = 'devsecops'
        IMAGE_NAME = 'learning-web'
        HARBOR_CREDENTIALS_ID = 'harbor-robot'
        GITLAB_CREDENTIALS_ID = 'gitlab-https'

        // Jenkins Agent 需要提前安装这些工具和本地 CA。
        TRIVY_BIN = '/opt/trivy/trivy'
        HARBOR_CA_CERT = '/usr/local/share/ca-certificates/devsecops-caddy-root.crt'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Preflight') {
            steps {
                script {
                    env.TARGET_GIT_REF = params.GIT_REF?.trim()
                    if (!env.TARGET_GIT_REF || !(env.TARGET_GIT_REF ==~ /^[A-Za-z0-9][A-Za-z0-9._\/-]*$/)) {
                        error('GIT_REF 为空或包含不允许的字符。')
                    }
                }
                sh '''
                    set -eu

                    test -d "$APP_DIR"
                    test -f "$APP_DIR/Dockerfile"
                    test -f "$MANIFEST_DIR/deployment.yaml"
                    test -f "$MANIFEST_DIR/service.yaml"
                    test -f "$GITOPS_FILE"

                    for command_name in git docker kubectl curl sed; do
                        command -v "$command_name" >/dev/null || {
                            echo "缺少命令: $command_name" >&2
                            exit 1
                        }
                    done
                    test -x "$TRIVY_BIN"
                    test -f "$HARBOR_CA_CERT"

                    git rev-parse --verify HEAD >/dev/null
                    echo "Commit: $(git rev-parse --short=12 HEAD)"
                    docker version --format '{{.Client.Version}}'
                    kubectl version --client=true
                    "$TRIVY_BIN" --version
                '''
            }
        }

        stage('Validate and Security Scan') {
            steps {
                sh '''
                    set -eu

                    # 渲染 Kustomize，不连接集群、不改变集群状态，也不要求 Jenkins Agent 持有 kubeconfig。
                    kubectl kustomize "$MANIFEST_DIR" > rendered-kustomization.yaml
                    test -s rendered-kustomization.yaml

                    # 扫描应用构建上下文中的依赖、配置和潜在 Secret。
                    "$TRIVY_BIN" fs \
                        --scanners vuln,misconfig,secret \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        --no-progress \
                        "$APP_DIR"

                    # 扫描 Kubernetes 配置；高危或严重配置问题阻断流水线。
                    "$TRIVY_BIN" config \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        --no-progress \
                        "$MANIFEST_DIR"
                '''
            }
        }

        stage('Prepare Image Reference') {
            steps {
                script {
                    def commit = sh(returnStdout: true, script: 'git rev-parse --short=12 HEAD').trim()
                    def requestedTag = params.IMAGE_TAG?.trim()
                    def imageTag = requestedTag ?: "${env.BUILD_NUMBER}-${commit}"

                    if (!(imageTag ==~ /^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$/)) {
                        error('IMAGE_TAG 只能包含字母、数字、点、下划线和连字符，且不能以分隔符开头。')
                    }

                    env.IMAGE_TAG = imageTag
                    env.IMAGE_REF = "${env.HARBOR_REGISTRY}/${env.HARBOR_PROJECT}/${env.IMAGE_NAME}:${imageTag}"
                    currentBuild.description = env.IMAGE_REF
                    echo "Image tag: ${env.IMAGE_TAG}"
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

                        # 构建上下文必须是 APP_DIR；Dockerfile 中的 COPY 文件就在此目录内。
                        docker build \
                            --pull=false \
                            --file "$APP_DIR/Dockerfile" \
                            --tag "$IMAGE_REF" \
                            "$APP_DIR"

                        docker image inspect "$IMAGE_REF" >/dev/null
                        docker push "$IMAGE_REF"
                    '''
                }
            }
        }

        stage('Resolve Immutable Digest') {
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
                        case "$digest" in
                            sha256:*) ;;
                            *)
                                echo "Harbor 没有返回合法的 Docker-Content-Digest: $digest" >&2
                                exit 1
                                ;;
                        esac

                        printf '%s/%s/%s@%s\n' \
                            "$HARBOR_REGISTRY" "$HARBOR_PROJECT" "$IMAGE_NAME" "$digest" > .image-reference
                        echo "Immutable image: $(cat .image-reference)"
                    '''
                }
            }
        }

        stage('Validate GitOps Image') {
            steps {
                sh '''
                    set -eu

                    image_reference="$(cat .image-reference)"
                    rendered_dir="$(mktemp -d)"
                    trap 'rm -rf "$rendered_dir"' EXIT

                    sed -E "s#^([[:space:]]*image:[[:space:]]*).*$#\\1${image_reference}#" \
                        "$GITOPS_FILE" > "$rendered_dir/deployment.yaml"
                    cp "$MANIFEST_DIR/service.yaml" "$rendered_dir/service.yaml"
                    cp "$MANIFEST_DIR/kustomization.yaml" "$rendered_dir/kustomization.yaml"

                    # 验证回写后的 Deployment 可以被 Kustomize 渲染，不直接部署。
                    kubectl kustomize "$rendered_dir" > rendered-gitops.yaml
                    grep -F "$image_reference" rendered-gitops.yaml >/dev/null
                '''
            }
        }

        stage('Commit GitOps Image') {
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
                            echo 'GitOps 清单已经指向该 digest，无需创建新提交。'
                            exit 0
                        fi

                        git commit -m "ci: update ${IMAGE_NAME} image to ${IMAGE_TAG} digest"
                        auth="$(printf '%s:%s' "$GIT_USER" "$GIT_TOKEN" | base64 | tr -d '\\n')"
                        git -c "http.extraheader=Authorization: Basic $auth" \
                            push origin "HEAD:refs/heads/${TARGET_GIT_REF}"
                    '''
                }
            }
        }

        stage('GitOps Handoff') {
            steps {
                script {
                    def imageReference = readFile('.image-reference').trim()
                    echo "已生成不可变镜像引用: ${imageReference}"
                    echo '如果 Argo CD Application 指向同一分支和路径，它将负责后续 Kubernetes 同步与健康检查。'
                }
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
