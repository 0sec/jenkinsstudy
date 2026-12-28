pipeline {
    agent {
        label 'linux-docker'
    }
    environment {
        REGISTRY = 'harbor.devsecops.test'
        PROJECT = 'devsecops'
        IMAGE = 'learning-web'
        TAG = "${BUILD_NUMBER}"
    }
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        stage('Build and Push') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'harbor-robot', usernameVariable: 'HARBOR_USER', passwordVariable: 'HARBOR_PASSWORD')]) {
                    sh '''
                        set +x
                        printf '%s' "$HARBOR_PASSWORD" | docker login "$REGISTRY" -u "$HARBOR_USER" --password-stdin
                        docker build -t "$REGISTRY/$PROJECT/$IMAGE:$TAG" devsecops-pipeline/sample-app
                        docker push "$REGISTRY/$PROJECT/$IMAGE:$TAG"
                    '''
                }
            }
        }
    }
    post {
        always {
            sh 'docker logout "$REGISTRY" >/dev/null 2>&1 || true'
        }
    }
}
