pipeline {
    agent any

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build Frontend Image') {
            steps {
                sh 'docker build -t fatheehazeenath/helplink-frontend:latest ./Frontend'
            }
        }

        stage('Build Backend Image') {
            steps {
                sh 'docker build -t fatheehazeenath/helplink-backend:latest ./backend'
            }
        }

        stage('Login to Docker Hub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'docker-hub-cred',
                    usernameVariable: 'DOCKERHUB_USER',
                    passwordVariable: 'DOCKERHUB_TOKEN'
                )]) {
                    sh 'echo "$DOCKERHUB_TOKEN" | docker login -u "$DOCKERHUB_USER" --password-stdin'
                }
            }
        }

        stage('Push Images') {
            steps {
                sh 'docker push fatheehazeenath/helplink-frontend:latest'
                sh 'docker push fatheehazeenath/helplink-backend:latest'
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }
    }
}
