
# TaskFlow — End-to-End DevOps & Cloud Infrastructure Project

A containerized **Python Flask & PostgreSQL REST API** built and evolved across seven progressive DevOps stages—from manual Linux deployment to automated CI/CD, Kubernetes orchestration, and modular **Terraform** Infrastructure as Code (IaC) with remote state locking.

---

## Architecture Overview

```mermaid
flowchart TD
    Dev[Developer Push / PR] --> GHA[GitHub Actions CI/CD]

    subgraph CI/CD Pipeline
        GHA --> TF[Terraform Job\nfmt · validate · plan]
        GHA --> Build[Build Job\npytest/syntax · Docker build & push]
        TF & Build --> Deploy[Deploy Job\nself-hosted runner -> kubectl rollout]
    end

    subgraph AWS Infrastructure via Terraform
        VPC[VPC 10.0.0.0/16]
        PubSub[Public Subnets\nap-south-1a / 1b]
        PrivSub[Private Subnets\nap-south-1a / 1b]
        EC2[EC2 Instance\nTaskFlow Container :80/:5000]
        RDS[(PostgreSQL RDS\nPort 5432)]
        S3[(S3 Remote State\n+ DynamoDB Lock)]

        VPC --> PubSub & PrivSub
        PubSub --> EC2
        PrivSub --> RDS
        EC2 -->|DATABASE_URL\nSG Chained :5432| RDS
        TF -.->|State & Locking| S3
    end

    Deploy --> K8s[Kubernetes Cluster\nDeployment + Service]
```

### Traffic & Infrastructure Flow
1. **CI/CD Automation (`.github/workflows/ci.yaml`):** Every push or pull request triggers parallel **Terraform validation/planning** on a self-hosted runner and **Docker image builds** pushed to Docker Hub (`airoli/taskflow:<git-sha>`), followed by a rolling Kubernetes deployment update.
2. **Network Isolation (`terraform/modules/vpc` & `security`):** Public subnets host the application tier, while private subnets isolate the PostgreSQL RDS instance. Security group chaining ensures RDS (`5432`) accepts traffic exclusively from the EC2 security group.
3. **Remote State & Locking (`terraform/provider.tf`):** Terraform state is stored remotely in S3 (`taskflow-tfstate`) with state locking (`taskflow-tflocks`) to prevent concurrent state corruption.

---

## Tech Stack

| Layer | Tools & Technologies |
| :--- | :--- |
| **Application** | Python 3.11, Flask, `psycopg2`, PostgreSQL |
| **Containerization** | Docker (`python:3.11-slim`), Docker Hub |
| **Orchestration** | Kubernetes (Deployments, Services, Rolling Updates) |
| **Infrastructure as Code** | Terraform (`>= 1.5.0`), Modular AWS Provider (`VPC`, `EC2`, `RDS`, `S3`, `DynamoDB`), Floci (Local AWS Emulator) |
| **CI/CD** | GitHub Actions (Cloud + Self-Hosted Linux Runner) |

---

## Repository Structure

```text
Taskflow/
├── .github/workflows/
│   └── ci.yaml                  # Automated Terraform plan, Docker build/push, and K8s rollout
├── k8s/                         # Kubernetes Deployment and Service manifests
├── terraform/
│   ├── modules/
│   │   ├── vpc/                 # VPC, Public/Private Subnets, IGW, Route Tables
│   │   ├── security/            # Chained EC2 & RDS Security Groups
│   │   ├── ec2/                 # EC2 Compute + user_data container bootstrap
│   │   └── rds/                 # Private PostgreSQL RDS + DB Subnet Group
│   ├── provider.tf              # AWS Provider & S3/DynamoDB remote backend config
│   ├── variables.tf             # Input variable definitions
│   ├── main.tf                  # Root module composition & DATABASE_URL wiring
│   ├── outputs.tf               # Exports EC2 Public IP, RDS Endpoint, and VPC ID
│   ├── dev.tfvars.example       # Sanitized Dev environment template
│   └── prod.tfvars.example      # Sanitized Prod environment template
├── app.py                       # Flask REST API (/healthz, /tasks CRUD)
├── Dockerfile                   # Container image definition
├── requirements.txt             # Python dependencies
└── start.sh                     # Local startup script
```

---

## Quick Start & Deployment Guide

### 1. Run Locally with Docker
```bash
docker build -t airoli/taskflow:latest .
docker run -d -p 5000:5000 \
  -e DATABASE_URL="postgresql://user:password@localhost:5432/taskflow" \
  airoli/taskflow:latest

# Verify health endpoint
curl http://localhost:5000/healthz
```

### 2. Deploy to Kubernetes
```bash
kubectl apply -f k8s/
kubectl rollout status deployment/taskflow
```

### 3. Provision AWS Infrastructure with Terraform (Local Floci / AWS)
1. **Configure Environment Variables:**
   ```bash
   cd terraform
   cp dev.tfvars.example dev.tfvars
   # Update db_password inside dev.tfvars
   ```
2. **Initialize Backend & Preview Plan:**
   ```bash
   export AWS_ACCESS_KEY_ID=test
   export AWS_SECRET_ACCESS_KEY=test
   export AWS_DEFAULT_REGION=ap-south-1

   terraform init
   terraform plan -var-file=dev.tfvars
   ```
3. **Apply Infrastructure & View Outputs:**
   ```bash
   terraform apply -var-file=dev.tfvars -auto-approve
   terraform output
   ```
4. **Teardown Infrastructure:**
   ```bash
   terraform destroy -var-file=dev.tfvars -auto-approve
   ```

---

## API Endpoints

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/healthz` | Health check probe returning `{"status": "ok"}` |
| `GET` | `/tasks` | Retrieve all tasks from PostgreSQL |
| `POST` | `/tasks` | Create a new task (`{"title": "Deploy with Terraform"}`) |
| `PUT` | `/tasks/<id>` | Update task title or completion status |
| `DELETE` | `/tasks/<id>` | Delete a task by ID |

---

## Seven-Stage Engineering Progression

1. **Linux & Runtime:** Built the Flask REST API on Ubuntu/WSL with shell scripting (`start.sh`) and `curl` verification.
2. **Networking & Reverse Proxy:** Configured Nginx reverse proxying (`80 -> 5000`) and firewall rules.
3. **Cloud Fundamentals:** Deployed compute, security groups, and object storage workflows on AWS.
4. **Containerization:** Packaged the application with `python:3.11-slim` and externalized database configuration via `DATABASE_URL`.
5. **CI/CD Automation:** Built multi-stage GitHub Actions pipelines with commit-SHA image tagging and self-hosted runner execution.
6. **Kubernetes Orchestration:** Managed multi-replica deployments, service exposure, and zero-downtime rolling updates.
7. **Infrastructure as Code (Terraform):** Codified the full multi-AZ network, chained security groups, PostgreSQL RDS, and EC2 runtime using reusable modules, `dev`/`prod` variable files, S3/DynamoDB remote state locking, and automated CI `terraform plan` checks.
