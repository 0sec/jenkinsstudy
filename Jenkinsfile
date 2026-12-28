pipeline {
    agent {
        label 'linux'
    }

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 35, unit: 'MINUTES')
    }

    parameters {
        choice(
            name: 'ARTIFACT_CHANNEL',
            choices: ['test', 'release'],
            description: 'test 发布到 maven-snapshots；release 发布到 maven-releases'
        )
        string(
            name: 'RELEASE_VERSION',
            defaultValue: '0.0.1',
            description: 'ARTIFACT_CHANNEL=release 时使用的不可变版本，不能带 -SNAPSHOT'
        )
    }

    environment {
        APP_DIR = 'devsecops-pipeline/java-app'
        GROUP_ID = 'com.example.devsecops'
        ARTIFACT_ID = 'java-app'
        BASE_VERSION = '0.0.1-SNAPSHOT'
        NEXUS_BASE_URL = 'https://nexus.devsecops.test/repository'
        NEXUS_SERVER_ID = 'nexus'
        NEXUS_CREDENTIALS_ID = 'nexus-maven'
        NEXUS_CA_CERT = '/usr/local/share/ca-certificates/devsecops-caddy-root.crt'
    }

    stages {
        stage('Checkout') {
            steps {
                deleteDir()
                checkout scm
            }
        }

        stage('Select Artifact Channel') {
            steps {
                script {
                    def shortCommit = sh(returnStdout: true, script: 'git rev-parse --short=12 HEAD').trim()
                    if (params.ARTIFACT_CHANNEL == 'test') {
                        env.PUBLISH_VERSION = "0.0.1-${env.BUILD_NUMBER}-${shortCommit}-SNAPSHOT"
                        env.NEXUS_REPOSITORY = 'maven-snapshots'
                    } else {
                        def releaseVersion = params.RELEASE_VERSION?.trim()
                        def branch = env.BRANCH_NAME ?: ''
                        def tag = env.TAG_NAME ?: ''
                        if (!(releaseVersion ==~ /^[0-9]+\.[0-9]+\.[0-9]+(?:[-.][A-Za-z0-9]+)*$/) || releaseVersion.endsWith('-SNAPSHOT')) {
                            error('RELEASE_VERSION 格式不合法或不能是 SNAPSHOT。')
                        }
                        if (!tag && !['main', 'devsecops'].contains(branch)) {
                            error('Release 制品只能从 main/devsecops 分支或 Tag 构建。')
                        }
                        env.PUBLISH_VERSION = releaseVersion
                        env.NEXUS_REPOSITORY = 'maven-releases'
                    }
                    currentBuild.description = "${params.ARTIFACT_CHANNEL}:${env.PUBLISH_VERSION}"
                    echo "Publishing ${env.GROUP_ID}:${env.ARTIFACT_ID}:${env.PUBLISH_VERSION} to ${env.NEXUS_REPOSITORY}"
                }
            }
        }

        stage('Preflight') {
            steps {
                sh '''
                    set -eu
                    test -f "$APP_DIR/pom.xml"
                    test -f "$NEXUS_CA_CERT"
                    command -v java >/dev/null
                    command -v mvn >/dev/null
                    command -v curl >/dev/null
                    grep -F "<version>${BASE_VERSION}</version>" "$APP_DIR/pom.xml" >/dev/null
                '''
            }
        }

        stage('Build and Test Once') {
            steps {
                dir(env.APP_DIR) {
                    sh 'mvn -B -ntp clean verify'
                }
            }
        }

        stage('Release Approval') {
            when {
                expression { return params.ARTIFACT_CHANNEL == 'release' }
            }
            input {
                message '请确认测试结果、变更记录和版本号后发布 Nexus Release 制品。'
                ok '批准 Release 发布'
                submitter 'release-manager'
            }
            steps {
                echo "Release approval granted for ${env.PUBLISH_VERSION}."
            }
        }

        stage('Prepare Maven Settings and POM') {
            steps {
                script {
                    writeFile file: 'nexus-settings.xml', text: '''<?xml version="1.0" encoding="UTF-8"?>
<settings xmlns="http://maven.apache.org/SETTINGS/1.0.0"
          xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
          xsi:schemaLocation="http://maven.apache.org/SETTINGS/1.0.0 https://maven.apache.org/xsd/settings-1.0.0.xsd">
  <servers>
    <server>
      <id>nexus</id>
      <username>${env.NEXUS_USER}</username>
      <password>${env.NEXUS_PASSWORD}</password>
    </server>
  </servers>
</settings>
'''
                }
                sh '''
                    set -eu
                    sed "s#<version>${BASE_VERSION}</version>#<version>${PUBLISH_VERSION}</version>#" \
                        "$APP_DIR/pom.xml" > rendered-pom.xml
                    grep -F "<version>${PUBLISH_VERSION}</version>" rendered-pom.xml >/dev/null
                    cp "$APP_DIR/target/${ARTIFACT_ID}-${BASE_VERSION}.jar" \
                       "$APP_DIR/target/${ARTIFACT_ID}-${PUBLISH_VERSION}.jar"
                '''
            }
        }

        stage('Publish Test or Release Artifact') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: env.NEXUS_CREDENTIALS_ID,
                        usernameVariable: 'NEXUS_USER',
                        passwordVariable: 'NEXUS_PASSWORD'
                    )
                ]) {
                    sh '''
                        set -eu
                        artifact_file="$APP_DIR/target/${ARTIFACT_ID}-${PUBLISH_VERSION}.jar"
                        test -f "$artifact_file"
                        mvn -B -ntp \
                            -s "$WORKSPACE/nexus-settings.xml" \
                            org.apache.maven.plugins:maven-deploy-plugin:3.1.4:deploy-file \
                            -Dfile="$artifact_file" \
                            -DpomFile=rendered-pom.xml \
                            -DrepositoryId="$NEXUS_SERVER_ID" \
                            -Durl="$NEXUS_BASE_URL/$NEXUS_REPOSITORY/" \
                            -DgeneratePom=false \
                            -DretryFailedDeploymentCount=3
                    '''
                }
            }
        }

        stage('Verify Nexus Metadata') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: env.NEXUS_CREDENTIALS_ID,
                        usernameVariable: 'NEXUS_USER',
                        passwordVariable: 'NEXUS_PASSWORD'
                    )
                ]) {
                    sh '''
                        set -eu
                        group_path="$(printf '%s' "$GROUP_ID" | tr '.' '/')"
                        metadata_url="$NEXUS_BASE_URL/$NEXUS_REPOSITORY/$group_path/$ARTIFACT_ID/$PUBLISH_VERSION/maven-metadata.xml"
                        curl --fail --silent --show-error \
                            --cacert "$NEXUS_CA_CERT" \
                            --user "$NEXUS_USER:$NEXUS_PASSWORD" \
                            "$metadata_url" --output nexus-maven-metadata.xml
                        test -s nexus-maven-metadata.xml
                        grep -F "$PUBLISH_VERSION" nexus-maven-metadata.xml >/dev/null
                        printf 'channel=%s\nrepository=%s\nversion=%s\nmetadata=%s\n' \
                            "$ARTIFACT_CHANNEL" "$NEXUS_REPOSITORY" "$PUBLISH_VERSION" "$metadata_url" \
                            > nexus-publish-info.txt
                        cat nexus-publish-info.txt
                    '''
                }
            }
        }
    }

    post {
        always {
            junit allowEmptyResults: true,
                  testResults: "${env.APP_DIR}/target/surefire-reports/TEST-*.xml"
            archiveArtifacts artifacts: "${env.APP_DIR}/target/*-${env.PUBLISH_VERSION ?: '*'}.*,rendered-pom.xml,nexus-maven-metadata.xml,nexus-publish-info.txt",
                             allowEmptyArchive: true,
                             fingerprint: true
            sh 'rm -f "$WORKSPACE/nexus-settings.xml"'
        }
    }
}
