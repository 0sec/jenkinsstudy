pipeline {
    agent {
        label 'linux'
    }

    options {
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 45, unit: 'MINUTES')
        disableConcurrentBuilds(abortPrevious: true)
        buildDiscarder(logRotator(numToKeepStr: '30', artifactNumToKeepStr: '10'))
    }

    parameters {
        choice(name: 'DEPLOY_ENV', choices: ['dev', 'test', 'prod'], description: '目标环境')
        booleanParam(name: 'RUN_SECURITY_SCAN', defaultValue: true, description: '是否执行 Trivy 文件扫描')
        booleanParam(name: 'DRY_RUN_DEPLOY', defaultValue: true, description: '只生成部署交接信息，不直接修改集群')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/java-app'
        BUILD_EVIDENCE = 'build-evidence.txt'
        TRIVY_BIN = '/opt/trivy/trivy'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Context and Tool Check') {
            steps {
                script {
                    if (params.DEPLOY_ENV == 'prod' && !env.TAG_NAME && env.BRANCH_NAME != 'main' && env.BRANCH_NAME != 'devsecops') {
                        error('生产只能从 main/devsecops 或 Tag 构建。')
                    }
                    currentBuild.displayName = "#${env.BUILD_NUMBER} ${params.DEPLOY_ENV}"
                }
                sh '''
                    set -eu
                    test -f "$APP_DIR/pom.xml"
                    command -v java >/dev/null
                    command -v mvn >/dev/null
                    java -version
                    mvn -version
                '''
            }
        }

        stage('Build, Test and Scan') {
            parallel {
                stage('Maven Build and Test') {
                    steps {
                        dir(env.APP_DIR) {
                            sh 'mvn -B -ntp clean verify'
                        }
                    }
                }
                stage('Security Gate') {
                    when {
                        expression { return params.RUN_SECURITY_SCAN }
                    }
                    steps {
                        sh '''
                            set -eu
                            if [ ! -x "$TRIVY_BIN" ]; then
                                echo 'Trivy 不存在；该黄金模板要求安全扫描工具已安装。' >&2
                                exit 1
                            fi
                            "$TRIVY_BIN" fs \
                                --scanners vuln,misconfig,secret \
                                --severity HIGH,CRITICAL \
                                --exit-code 1 \
                                --no-progress \
                                "$APP_DIR"
                        '''
                    }
                }
            }
        }

        stage('Package Evidence') {
            steps {
                sh '''
                    set -eu
                    sha="${GIT_COMMIT:-unknown}"
                    printf 'job=%s\nbuild=%s\nbranch=%s\ncommit=%s\nenvironment=%s\n' \
                        "$JOB_NAME" "$BUILD_NUMBER" "${BRANCH_NAME:-n/a}" "$sha" "$DEPLOY_ENV" \
                        > "$BUILD_EVIDENCE"
                '''
                archiveArtifacts artifacts: "${env.APP_DIR}/target/*.jar,${env.BUILD_EVIDENCE}",
                                 allowEmptyArchive: false,
                                 fingerprint: true
            }
        }

        stage('Production Approval') {
            when {
                expression { return params.DEPLOY_ENV == 'prod' }
            }
            input {
                message '请确认安全门禁、测试证据、变更单和回滚方案后继续。'
                ok '批准发布交接'
                submitter 'release-manager'
            }
            steps {
                echo '生产审批通过。'
            }
        }

        stage('Deployment Handoff') {
            steps {
                script {
                    if (params.DRY_RUN_DEPLOY) {
                        echo 'DRY_RUN_DEPLOY=true：仅输出交接信息；实际部署应由 GitOps 或受控发布 Job 完成。'
                    } else {
                        echo '此黄金模板不直接执行集群写操作，请接入 05-enterprise-cases/30、37 或 32 的受控部署模式。'
                    }
                }
            }
        }
    }

    post {
        always {
            junit allowEmptyResults: true,
                  testResults: "${env.APP_DIR}/target/surefire-reports/TEST-*.xml"
            echo "build=${env.BUILD_NUMBER}; result=${currentBuild.currentResult}; url=${env.BUILD_URL ?: 'n/a'}"
        }
        failure {
            echo '失败构建必须保留测试、扫描、构建证据，并发送通知；不能用回滚成功伪装成功。'
        }
        cleanup {
            deleteDir()
        }
    }
}
