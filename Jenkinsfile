pipeline {
    agent {
        label 'linux'
    }

    options {
        skipDefaultCheckout(true)
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        APP_DIR = 'devsecops-pipeline/java-app'
        GROUP_ID = 'com.example.devsecops'
        ARTIFACT_ID = 'java-app'
        MAVEN_VERSION = '0.0.1-SNAPSHOT'

        NEXUS_BASE_URL = 'https://nexus.devsecops.test/repository'
        NEXUS_REPOSITORY = 'maven-snapshots'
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

        stage('Preflight') {
            steps {
                sh '''
                    set -eu
                    test -f "$APP_DIR/pom.xml"
                    test -f "$NEXUS_CA_CERT"
                    command -v java >/dev/null
                    command -v mvn >/dev/null
                    command -v curl >/dev/null
                    java -version
                    mvn -version

                    # 本案例固定发布 SNAPSHOT，避免把 SNAPSHOT 错推到 release 仓库。
                    grep -F "<version>${MAVEN_VERSION}</version>" "$APP_DIR/pom.xml" >/dev/null
                '''
            }
        }

        stage('Build and Test') {
            steps {
                dir(env.APP_DIR) {
                    sh 'mvn -B -ntp clean verify'
                }
            }
        }

        stage('Prepare Maven Settings') {
            steps {
                script {
                    // 只写入环境变量引用，不把 Nexus 用户名和密码写入文件或 Git。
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
            }
        }

        stage('Publish JAR and POM to Nexus') {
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
                        artifact_file="$APP_DIR/target/${ARTIFACT_ID}-${MAVEN_VERSION}.jar"
                        test -f "$artifact_file"

                        # deploy-file 同时发布 JAR 和现有 POM，不把秘密写入命令行参数。
                        mvn -B -ntp \
                            -s "$WORKSPACE/nexus-settings.xml" \
                            org.apache.maven.plugins:maven-deploy-plugin:3.1.4:deploy-file \
                            -Dfile="$artifact_file" \
                            -DpomFile="$APP_DIR/pom.xml" \
                            -DrepositoryId="$NEXUS_SERVER_ID" \
                            -Durl="$NEXUS_BASE_URL/$NEXUS_REPOSITORY/" \
                            -DgeneratePom=false \
                            -DretryFailedDeploymentCount=3
                    '''
                }
            }
        }

        stage('Verify Nexus Component') {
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
                        metadata_url="$NEXUS_BASE_URL/$NEXUS_REPOSITORY/$group_path/$ARTIFACT_ID/$MAVEN_VERSION/maven-metadata.xml"

                        curl --fail --silent --show-error \
                            --cacert "$NEXUS_CA_CERT" \
                            --user "$NEXUS_USER:$NEXUS_PASSWORD" \
                            "$metadata_url" \
                            --output nexus-maven-metadata.xml

                        test -s nexus-maven-metadata.xml
                        grep -F "$MAVEN_VERSION" nexus-maven-metadata.xml >/dev/null
                        printf 'Nexus repository: %s\nArtifact: %s:%s:%s\nMetadata: %s\n' \
                            "$NEXUS_REPOSITORY" "$GROUP_ID" "$ARTIFACT_ID" "$MAVEN_VERSION" "$metadata_url" \
                            > nexus-publish-info.txt
                        cat nexus-publish-info.txt
                    '''
                }
            }
        }
    }

    post {
        always {
            junit allowEmptyResults: false,
                  testResults: "${env.APP_DIR}/target/surefire-reports/TEST-*.xml"
            archiveArtifacts artifacts: "${env.APP_DIR}/target/*.jar,nexus-maven-metadata.xml,nexus-publish-info.txt",
                             allowEmptyArchive: true,
                             fingerprint: true
            sh 'rm -f "$WORKSPACE/nexus-settings.xml"'
        }
    }
}
