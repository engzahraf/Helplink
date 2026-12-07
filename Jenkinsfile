pipeline {
    agent any

    environment {
        FRONTEND_IMAGE = 'ghcr.io/engzahraf/helplink-frontend'
        BACKEND_IMAGE = 'ghcr.io/engzahraf/helplink-backend'
        MYSQL_IMAGE = 'ghcr.io/engzahraf/helplink-mysql'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Prepare image tags') {
            steps {
                script {
                    // Multibranch Pipeline sets TAG_NAME for a tag build.
                    env.IMAGE_TAG = env.TAG_NAME ?: 'latest'
                    env.COMMIT_TAG = env.GIT_COMMIT.take(12)
                }
            }
        }

        stage('Build Docker images') {
            steps {
                sh '''
                    docker build -t "$FRONTEND_IMAGE:$IMAGE_TAG" -t "$FRONTEND_IMAGE:sha-$COMMIT_TAG" ./Frontend
                    docker build -t "$BACKEND_IMAGE:$IMAGE_TAG" -t "$BACKEND_IMAGE:sha-$COMMIT_TAG" ./backend
                    docker build -f ./backend/Dockerfile.mysql -t "$MYSQL_IMAGE:$IMAGE_TAG" -t "$MYSQL_IMAGE:sha-$COMMIT_TAG" ./backend
                '''
            }
        }

        stage('Publish images to GHCR') {
            when {
                anyOf {
                    branch 'main'
                    buildingTag()
                }
            }
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'ghcr-credentials',
                    usernameVariable: 'GHCR_USER',
                    passwordVariable: 'GHCR_TOKEN'
                )]) {
                    sh '''
                        echo "$GHCR_TOKEN" | docker login ghcr.io -u "$GHCR_USER" --password-stdin
                        docker push "$FRONTEND_IMAGE:$IMAGE_TAG"
                        docker push "$FRONTEND_IMAGE:sha-$COMMIT_TAG"
                        docker push "$BACKEND_IMAGE:$IMAGE_TAG"
                        docker push "$BACKEND_IMAGE:sha-$COMMIT_TAG"
                        docker push "$MYSQL_IMAGE:$IMAGE_TAG"
                        docker push "$MYSQL_IMAGE:sha-$COMMIT_TAG"
                    '''
                }
            }
        }
    }

    post {
        always {
            sh 'docker logout ghcr.io || true'
        }
    }
}
