pipeline {
    agent {
        label 'linux-docker'
    }
    environment {
        REGISTRY = 'harbor.devsecops.test'
        PROJECT = 'devsecops'
        IMAGE = 'learning-web'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }
    stages {
        stage('Build') {
            steps {
                sh 'docker build -t "$REGISTRY/$PROJECT/$IMAGE:$IMAGE_TAG" .'
            }
        }
        stage('Push') {
            steps {
                withCredentials([
                    usernamePassword(credentialsId: 'harbor-robot', usernameVariable: 'HARBOR_USER', passwordVariable: 'HARBOR_PASSWORD')
                ]) {
                    sh '''
                        set +x
                        printf '%s' "$HARBOR_PASSWORD" | docker login "$REGISTRY" -u "$HARBOR_USER" --password-stdin
                        docker push "$REGISTRY/$PROJECT/$IMAGE:$IMAGE_TAG"
                    '''
                }
            }
        }
    }
}
