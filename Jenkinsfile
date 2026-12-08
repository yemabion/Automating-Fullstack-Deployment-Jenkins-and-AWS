
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        AWS_DEFAULT_REGION = 'us-east-1'
        ECR_FRONTEND = 'fullstack-cicd-frontend'
        ECR_BACKEND = 'fullstack-cicd-backend'
        ECS_CLUSTER = 'fullstack-cicd-cluster'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse HEAD',
                        returnStdout: true
                    ).trim()
                    env.AWS_ACCOUNT_ID = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()
                    env.ECR_REGISTRY =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_DEFAULT_REGION}.amazonaws.com"
                }
            }
        }

        stage('Test Backend') {
            steps {
                dir('backend') {
                    sh 'npm ci'
                    sh 'npm test'
                }
            }
        }

        stage('Test Frontend') {
            steps {
                dir('frontend') {
                    sh 'npm ci'
                    sh 'npm test'
                    sh 'npm run build'
                }
            }
        }

        stage('Build Docker Images') {
            steps {
                sh '''
                    docker build -t $ECR_REGISTRY/$ECR_BACKEND:$IMAGE_TAG ./backend
                    docker build -t $ECR_REGISTRY/$ECR_FRONTEND:$IMAGE_TAG ./frontend
                '''
            }
        }

        stage('Push Images to ECR') {
            steps {
                sh '''
                    aws ecr get-login-password --region $AWS_DEFAULT_REGION |
                    docker login --username AWS --password-stdin $ECR_REGISTRY

                    docker push $ECR_REGISTRY/$ECR_BACKEND:$IMAGE_TAG
                    docker push $ECR_REGISTRY/$ECR_FRONTEND:$IMAGE_TAG
                '''
            }
        }

        stage('Deploy to ECS') {
            steps {
                script {
                    deployService('backend', 'backend')
                    deployService('frontend', 'frontend')
                }
            }
        }
    }

    post {
        success {
            echo 'Both application services have been deployed successfully.'
        }
        failure {
            echo 'Pipeline failed. Review the stage logs before retrying.'
        }
        always {
            sh 'docker image prune -f || true'
        }
    }
}

def deployService(String component, String containerName) {
    def taskFamily = "fullstack-cicd-${component}"
    def serviceName = "fullstack-cicd-${component}-service"
    def repository = "fullstack-cicd-${component}"

    withEnv([
        "TASK_FAMILY=${taskFamily}",
        "SERVICE_NAME=${serviceName}",
        "CONTAINER_NAME=${containerName}",
        "IMAGE_URI=${env.ECR_REGISTRY}/${repository}:${env.IMAGE_TAG}"
    ]) {
        sh '''
            aws ecs describe-task-definition \
              --task-definition "$TASK_FAMILY" \
              --query taskDefinition \
              --output json > task-definition.json

            python3 - <<'PY'
import json
import os

with open("task-definition.json") as f:
    task = json.load(f)

for key in [
    "taskDefinitionArn", "revision", "status",
    "requiresAttributes", "compatibilities",
    "registeredAt", "registeredBy", "deregisteredAt"
]:
    task.pop(key, None)

found = False
for container in task["containerDefinitions"]:
    if container["name"] == os.environ["CONTAINER_NAME"]:
        container["image"] = os.environ["IMAGE_URI"]
        found = True

if not found:
    raise SystemExit("Expected container not found in task definition")

with open("task-definition.json", "w") as f:
    json.dump(task, f)
PY

            TASK_ARN=$(aws ecs register-task-definition \
              --cli-input-json file://task-definition.json \
              --query 'taskDefinition.taskDefinitionArn' \
              --output text)

            aws ecs update-service \
              --cluster "$ECS_CLUSTER" \
              --service "$SERVICE_NAME" \
              --task-definition "$TASK_ARN"

            aws ecs wait services-stable \
              --cluster "$ECS_CLUSTER" \
              --services "$SERVICE_NAME"
        '''
    }
}
