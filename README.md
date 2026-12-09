# Automating Full-Stack Application Deployment with Jenkins, Docker & AWS ECS Fargate

A hands-on DevOps project demonstrating an automated CI/CD workflow for a containerized React frontend and Express backend using Jenkins, Docker, Amazon ECR, Amazon ECS Fargate, and Terraform.

> **Project status:** Deployment successfully tested and validated. The temporary AWS application infrastructure has since been destroyed to avoid ongoing charges. The source code and Terraform configuration remain in this repository.

## Project overview

The goal of this project was to automate the build, test, containerization, image publishing, and deployment of a full-stack application.

- **Frontend:** React 18, migrated to Vite, with tests executed using Vitest.
- **Backend:** Node.js and Express, with automated tests.
- **Containerization:** Docker images for frontend and backend.
- **CI/CD:** Jenkins pipeline triggered by GitHub push webhooks.
- **Registry:** Amazon Elastic Container Registry (ECR).
- **Runtime:** Amazon ECS with AWS Fargate.
- **Infrastructure as Code:** Terraform.
- **Networking:** Custom VPC across two Availability Zones, public/private subnets, Internet Gateway, NAT Gateway, Application Load Balancers, and security groups.
- **Operations:** IAM roles, Systems Manager access for the Jenkins EC2 host, and CloudWatch log groups.
- **Terraform state:** S3 remote state with versioning and encryption, plus DynamoDB state locking.

## Architecture
![AWS Full-Stack Deployment Architecture](architecture.png)

The design separates public ingress from application workloads running in private subnets.

```mermaid
flowchart TB
    Dev[Developer] -->|Git push| GH[GitHub repository]
    GH -->|Webhook| J[Jenkins on EC2]
    J --> Tests[Frontend and backend tests]
    Tests --> Docker[Docker image builds]
    Docker --> ECR[Amazon ECR]
    J -->|Update services| ECS[ECS Fargate]
    User[Application user] --> ALB[Public Application Load Balancer]
    ALB --> FALB[Frontend internal load balancer]
    ALB --> BALB[Backend internal load balancer]
    FALB --> FE[Frontend ECS service]
    BALB --> BE[Backend ECS service]
    FE --> Logs[CloudWatch]
    BE --> Logs
    J --> Logs
```

The AWS network was provisioned across two Availability Zones with public and private subnets. The public load balancer handled inbound application traffic, while ECS workloads ran in private subnets. Internal load balancers routed traffic to the frontend and backend services.

## CI/CD workflow

1. A developer pushes a change to GitHub.
2. GitHub sends a push webhook to Jenkins.
3. Jenkins checks out the source code.
4. The pipeline runs backend and frontend tests.
5. Docker builds the frontend and backend images.
6. Jenkins authenticates to ECR using its assigned IAM role and publishes the images.
7. The pipeline updates ECS services to deploy the new task definitions/images.
8. ECS runs the containers on AWS Fargate.
9. CloudWatch log groups provide application and service log destinations.

The GitHub webhook was tested successfully: a repository push automatically started a Jenkins build, and the pipeline completed successfully.

## Infrastructure design

Terraform provisions:

- A custom VPC with public and private subnets across two Availability Zones.
- Internet Gateway, NAT Gateway, route tables, and subnet associations.
- Security groups controlling traffic between the public entry point, internal load balancers, and ECS services.
- A public Application Load Balancer and internal frontend/backend load balancers.
- ECS cluster, task definitions, and frontend/backend Fargate services.
- ECR repositories for frontend and backend images.
- IAM roles and policies for Jenkins, ECS task execution, and application tasks.
- CloudWatch log groups.
- A separate bootstrap configuration for the Terraform S3 state bucket and DynamoDB lock table.

### Terraform state management

The main Terraform configuration uses an S3 backend. The state bucket was configured with:
- S3 versioning enabled.
- Server-side encryption using AES-256.
- S3 Block Public Access enabled.
- DynamoDB state locking.

The state bucket and DynamoDB lock table were intentionally retained after the application infrastructure was destroyed, so the Terraform state remains available.

## Validation and results

The project was deployed and tested in AWS before teardown.

- Backend automated tests passed.
- Frontend automated tests passed.
- Docker images built successfully.
- Frontend and backend images were pushed to ECR.
- Jenkins pipeline completed successfully.
- GitHub push webhook automatically triggered a Jenkins build.
- ECS frontend and backend services reached their desired task counts.
- Application Load Balancer routing was tested.
- The frontend returned HTTP 200.
- The backend health endpoint returned HTTP 200.
- The application status endpoint returned a successful response.

The deployed application was reachable through the public Application Load Balancer during validation. The AWS application infrastructure has since been destroyed; the historical deployment endpoint is therefore no longer expected to be available.

## Repository structure

```text
.
├── backend/              # Express backend application and tests
├── frontend/             # React frontend application and tests
├── terraform/            # AWS infrastructure as code
│   └── bootstrap/        # S3 state bucket and DynamoDB lock table
├── Jenkinsfile           # Jenkins CI/CD pipeline
└── README.md
```

## Run the application locally

Install dependencies in each application directory and use the scripts defined in the respective `package.json` files.

Backend:
```bash
cd backend
npm ci
npm test
```

Frontend:
```bash
cd frontend
npm ci
npm test
```

Refer to each application's configuration and environment-variable requirements before starting the development servers.

## Security and cost considerations

- Jenkins used an EC2 IAM role for AWS access rather than long-lived AWS access keys.
- Systems Manager was used for EC2 administration.
- ECS workloads were placed in private subnets.
- Terraform state was stored remotely with encryption and versioning.
- The Jenkins web interface was publicly reachable over HTTP on port 8080 to satisfy the challenge's accessibility requirement. This is a known hardening gap; a production deployment should use HTTPS, stronger access restrictions, and appropriate authentication controls.
- NAT Gateways, load balancers, EC2 instances, and Fargate tasks can incur ongoing charges. The application infrastructure was destroyed after validation to control costs.

## Technologies

React 18 · Vite · Vitest · Node.js · Express · Docker · Jenkins · GitHub Webhooks · AWS EC2 · Amazon ECR · Amazon ECS Fargate · Application Load Balancer · VPC · IAM · Systems Manager · CloudWatch · Terraform · Amazon S3 · DynamoDB

## Key takeaways

This project provided practical experience designing and implementing a full-stack CI/CD workflow, integrating Jenkins with GitHub webhooks, building and publishing container images, deploying services to ECS Fargate, provisioning AWS networking and compute resources with Terraform, validating application endpoints, and managing infrastructure teardown to control cloud costs.
