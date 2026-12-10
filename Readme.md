# Wisecow Application – Kubernetes Deployment with CI/CD and TLS

## AccuKnox DevOps Trainee Practical Assessment

**Problem Statement 1: Containerisation and Deployment of Wisecow Application on Kubernetes**

---

## 1. Project Overview

This project demonstrates the containerisation and deployment of the Wisecow application on a Kubernetes environment.

The application is packaged using Docker and deployed on a Kubernetes cluster using Kind. An automated CI/CD pipeline is implemented using GitHub Actions to build and push Docker images to Docker Hub and automatically deploy updated application versions to Kubernetes.

The application is secured using HTTPS with Let's Encrypt certificates managed by cert-manager and exposed through the F5 NGINX Ingress Controller.

### Project Objectives

- Containerise the Wisecow application using Docker.
- Build and publish Docker images to Docker Hub.
- Deploy the application on Kubernetes.
- Configure Kubernetes Deployment and Service resources.
- Configure NGINX Ingress for external application access.
- Implement TLS communication using cert-manager and Let's Encrypt.
- Automate Docker image build and push using GitHub Actions.
- Implement Continuous Deployment to Kubernetes after successful image builds.

---
## architecture 



---

## 2. Technology Stack

| Technology | Purpose |
|---|---|
| AWS EC2 | Hosting the Kubernetes environment |
| Ubuntu | Operating system |
| Docker | Application containerisation |
| Docker Hub | Container image registry |
| Kubernetes | Container orchestration |
| Kind | Local Kubernetes cluster running on EC2 |
| Helm | Kubernetes package management |
| F5 NGINX Ingress Controller | External traffic routing |
| cert-manager | TLS certificate management |
| Let's Encrypt | Free SSL/TLS certificates |
| GitHub Actions | CI/CD automation |
| GitHub Self-hosted Runner | Executes CI/CD pipeline on EC2 |

---

## 3. Project Architecture

The following architecture illustrates the complete deployment workflow.

```text
                 Developer
                     |
                     |
              Push Code to GitHub
                     |
                     v
              GitHub Repository
                     |
                     v
              GitHub Actions
                     |
              Self-hosted Runner
                  (AWS EC2)
                     |
             +-------+-------+
             |               |
             v               |
        Docker Build         |
             |               |
             v               |
        Docker Hub           |
       Push Image            |
             |               |
             v               |
       Updated Image         |
             |               |
             v               |
       Kubernetes Deployment
             |
             v
       Wisecow Application
             |
             v
       Kubernetes Service
             |
             v
       NGINX Ingress Controller
             |
             v
       TLS / HTTPS Communication
             |
             v
       Let's Encrypt Certificate
             |
             v
       User Accesses Application
```

---

# 4. AWS EC2 Environment Setup

An Ubuntu EC2 instance was created to host the Docker environment and Kind Kubernetes cluster.

### Connect to EC2

```bash
ssh -i "wisecow-Deployment.pem" ubuntu@YOUR_EC2_PUBLIC_IP
```

### Update packages

```bash
sudo apt update
sudo apt upgrade -y
```

### Verify installed tools

```bash
docker --version
kubectl version --client
kind version
helm version
```

> Docker, kubectl, Kind and Helm must be installed before proceeding with the Kubernetes deployment.

---

# 5. Application Containerisation Using Docker

### Clone the original Wisecow repository

Original application repository:

https://github.com/nyrahul/wisecow

```bash
git clone https://github.com/nyrahul/wisecow.git
```

The application source code and Dockerfile were prepared for containerisation in the assessment repository.

### Build Docker image

```bash
docker build -t wisecow-app:latest .
```

### Verify Docker image

```bash
docker images
```

### Run the container locally

```bash
docker run -d \
  --name wisecow-container \
  -p 4499:4499 \
  wisecow-app:latest
```

### Check running container

```bash
docker ps
```

### Check application logs

```bash
docker logs wisecow-container
```

### Test application

Open:

```text
http://YOUR_EC2_PUBLIC_IP:4499
```

### Stop the container

```bash
docker stop wisecow-container
```

> The standalone Docker container is used for testing. Kubernetes runs the application separately using its Deployment and Pods.

---

# 6. Push Docker Image to Docker Hub

Docker Hub is used as the container image registry.

### Login to Docker Hub

```bash
docker login
```

### Tag the image

```bash
docker tag wisecow-app:latest \
  darjihardik/wisecow-app:latest
```

### Push image

```bash
docker push darjihardik/wisecow-app:latest
```

### Verify image

```bash
docker pull darjihardik/wisecow-app:latest
```

Docker Hub repository:

https://hub.docker.com/repositories/darjihardik

---

# 7. Kubernetes Cluster Setup Using Kind

Kind is used to create a Kubernetes cluster inside Docker on the EC2 instance.

### Create Kind cluster configuration

The cluster configuration maps EC2 ports 80 and 443 to the NGINX Ingress NodePorts 30080 and 30443.

Example configuration:

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4

nodes:
  - role: control-plane
    extraPortMappings:
      - containerPort: 30080
        hostPort: 80
        protocol: TCP

      - containerPort: 30443
        hostPort: 443
        protocol: TCP
```

Save this as:

```text
kind-config.yaml
```

### Create cluster

```bash
kind create cluster \
  --name wisecow-cluster \
  --config kind-config.yaml
```

### Verify cluster

```bash
kubectl cluster-info
```

```bash
kubectl get nodes
```

### Verify Kubernetes context

```bash
kubectl config current-context
```

Expected context:

```text
kind-wisecow-cluster
```

---

# 8. Kubernetes Application Deployment

The application is deployed using Kubernetes Deployment and Service resources.

### Kubernetes manifest files

```text
k8s/
├── deployment.yaml
├── service.yaml
├── ingress.yaml
├── cluster-issuer.yaml
├── certificate.yaml
└── nginx-values.yaml
```

### Deployment configuration

File: `k8s/deployment.yaml`

The Deployment manages two Wisecow application replicas.

Important configuration:

- Deployment name: `wisecow-deployment`
- Namespace: `wisecow`
- Replicas: 2
- Image: `darjihardik/wisecow-app:latest`
- Container port: `4499`

### Create namespace

```bash
kubectl create namespace wisecow
```

### Deploy application

```bash
kubectl apply -f k8s/deployment.yaml
```

### Verify Deployment

```bash
kubectl get deployments -n wisecow
```

```bash
kubectl get pods -n wisecow
```

### Service configuration

File: `k8s/service.yaml`

The Kubernetes Service exposes the application internally using ClusterIP.

Important configuration:

- Service name: `wisecow-service`
- Type: ClusterIP
- Port: 4499
- Target port: 4499

Apply Service:

```bash
kubectl apply -f k8s/service.yaml
```

Verify:

```bash
kubectl get svc -n wisecow
```

---

# 9. Install F5 NGINX Ingress Controller Using Helm

F5 NGINX Ingress Controller is used to route external HTTP and HTTPS traffic to the Wisecow application.

### Add Helm repository

```bash
helm repo add nginx-stable https://helm.nginx.com/stable
```

### Update repository

```bash
helm repo update
```

### Create namespace

```bash
kubectl create namespace nginx-ingress
```

### Configure NGINX Helm values

File: `k8s/nginx-values.yaml`

The configuration uses NodePort 30080 for HTTP and 30443 for HTTPS, matching the Kind host port mappings.

### Install NGINX Ingress Controller

```bash
helm install nginx-ingress nginx-stable/nginx-ingress \
  --namespace nginx-ingress \
  -f k8s/nginx-values.yaml
```

For an existing release, update it with:

```bash
helm upgrade nginx-ingress nginx-stable/nginx-ingress \
  --namespace nginx-ingress \
  -f k8s/nginx-values.yaml
```

### Verify NGINX controller

```bash
kubectl get pods -n nginx-ingress
```

```bash
kubectl get svc -n nginx-ingress
```

```bash
kubectl get ingressclass
```

The IngressClass used by the application is:

```text
nginx
```

---

# 10. Configure TLS Using cert-manager and Let's Encrypt

cert-manager automates TLS certificate issuance and renewal.

### Install cert-manager using Helm

```bash
helm repo add jetstack https://charts.jetstack.io
```

```bash
helm repo update
```

```bash
kubectl create namespace cert-manager
```

```bash
helm install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  --version v1.21.3 \
  --set crds.enabled=true
```

### Verify cert-manager

```bash
kubectl get pods -n cert-manager
```

All cert-manager components should be running.

### Configure Let's Encrypt ClusterIssuer

File: `k8s/cluster-issuer.yaml`

The ClusterIssuer configures the Let's Encrypt production ACME server and uses HTTP-01 validation through the NGINX Ingress Controller.

Important settings:

- Issuer name: `letsencrypt-prod`
- ACME server: `https://acme-v02.api.letsencrypt.org/directory`
- Ingress class: `nginx`
- Email: Your registered email address

Apply the ClusterIssuer:

```bash
kubectl apply -f k8s/cluster-issuer.yaml
```

Verify:

```bash
kubectl get clusterissuer
```

```bash
kubectl describe clusterissuer letsencrypt-prod
```

Wait until the issuer reports:

```text
Ready: True
```

### Configure TLS Certificate

File: `k8s/certificate.yaml`

The Certificate resource requests a certificate for:

```text
16.59.21.208.nip.io
```

The certificate references:

```text
ClusterIssuer: letsencrypt-prod
Secret: wisecow-tls
Namespace: wisecow
```

Apply:

```bash
kubectl apply -f k8s/certificate.yaml
```

### Configure Ingress

File: `k8s/ingress.yaml`

Ingress configuration:

- Ingress name: `wisecow-ingress`
- Ingress class: `nginx`
- Host: `16.59.21.208.nip.io`
- TLS secret: `wisecow-tls`
- Backend Service: `wisecow-service`
- Backend port: `4499`

Apply:

```bash
kubectl apply -f k8s/ingress.yaml
```

### Verify certificate status

```bash
kubectl get certificate -n wisecow
```

```bash
kubectl describe certificate wisecow-tls -n wisecow
```

Check ACME resources if the certificate is pending:

```bash
kubectl get certificaterequest -n wisecow
kubectl get orders -n wisecow
kubectl get challenges -n wisecow
```

Check the TLS Secret:

```bash
kubectl get secret wisecow-tls -n wisecow
```

The expected successful certificate status is:

```text
READY: True
```

### Verify HTTPS

```bash
curl -I https://16.59.21.208.nip.io
```

Open the application:

https://16.59.21.208.nip.io

> The EC2 Security Group must allow inbound TCP traffic on ports 80 and 443. Let's Encrypt HTTP-01 validation also requires the hostname to resolve publicly to the EC2 instance and the challenge endpoint to be reachable.

---

# 11. CI/CD Implementation Using GitHub Actions

GitHub Actions automates Docker image building, pushing and Kubernetes deployment.

### CI/CD workflow

```text
.github/
└── workflows/
    └── ci-cd.yaml
```

### CI – Continuous Integration

Whenever code is pushed to the `main` branch:

1. GitHub Actions checks out the source code.
2. Docker Buildx prepares the image builder.
3. GitHub Actions authenticates with Docker Hub.
4. Docker builds the Wisecow image.
5. The image is pushed to Docker Hub.

### CD – Continuous Deployment

After a successful image build and push:

1. The self-hosted runner executes the deployment commands on EC2.
2. The workflow updates the Kubernetes Deployment with the new Git commit SHA image tag.
3. Kubernetes starts the updated application Pods.
4. The workflow waits for the Deployment rollout to complete.
5. The workflow checks the application Pods.

### Configure GitHub Actions Secrets

Navigate to:

```text
GitHub Repository
    → Settings
    → Secrets and variables
    → Actions
    → New repository secret
```

Create the following secrets:

| Secret | Value |
|---|---|
| `DOCKERHUB_USERNAME` | `darjihardik` |
| `DOCKERHUB_TOKEN` | Docker Hub access token |

### Configure Self-hosted Runner

Navigate to:

```text
GitHub Repository
    → Settings
    → Actions
    → Runners
    → New self-hosted runner
```

Select Linux and x64.

Follow the runner installation and registration commands displayed by GitHub on your EC2 instance.

Run the runner as a service:

```bash
sudo ./svc.sh install ubuntu
sudo ./svc.sh start
sudo ./svc.sh status
```

Verify the runner in GitHub:

```text
Settings → Actions → Runners
```

The runner should show an Idle status when available to accept jobs.

### GitHub Actions workflow

File: `.github/workflows/ci-cd.yaml`

The workflow performs Docker image building, Docker Hub publishing and Kubernetes deployment using the self-hosted runner.

The image is published with two tags:

```text
darjihardik/wisecow-app:latest
darjihardik/wisecow-app:<Git-Commit-SHA>
```

Kubernetes uses the unique commit SHA tag to deploy the exact image built for that commit.

### Trigger the CI/CD pipeline

From your local project directory:

```bash
git add .
git commit -m "Add CI-CD pipeline"
git push origin main
```

Every new push to `main` triggers the workflow.

### Monitor GitHub Actions

Navigate to:

```text
GitHub Repository → Actions
```

Verify that these workflow steps complete successfully:

- Checkout Repository
- Set up Docker Buildx
- Login to Docker Hub
- Build and Push Docker Image
- Deploy to Kubernetes

---

# 12. Verify Automatic Kubernetes Deployment

After the GitHub Actions workflow completes successfully, connect to EC2.

### Verify updated Deployment image

```bash
kubectl get deployment wisecow-deployment \
  -n wisecow \
  -o jsonpath='{.spec.template.spec.containers[0].image}'

echo
```

Expected image format:

```text
darjihardik/wisecow-app:<Git-Commit-SHA>
```

### Verify Pods

```bash
kubectl get pods -n wisecow
```

### Verify Deployment

```bash
kubectl get deployment wisecow-deployment -n wisecow
```

### Check rollout status

```bash
kubectl rollout status deployment/wisecow-deployment \
  -n wisecow
```

### Verify Service

```bash
kubectl get svc -n wisecow
```

### Verify Ingress

```bash
kubectl get ingress -n wisecow
```

### Verify TLS Certificate

```bash
kubectl get certificate -n wisecow
```

### Verify HTTPS

```bash
curl -I https://16.59.21.208.nip.io
```

---

# 13. Useful Kubernetes Troubleshooting Commands

| Purpose | Command |
|---|---|
| View all namespaces | `kubectl get namespaces` |
| View all Pods | `kubectl get pods -A` |
| View application Pods | `kubectl get pods -n wisecow` |
| View Deployment | `kubectl get deployment -n wisecow` |
| Describe a Pod | `kubectl describe pod POD_NAME -n wisecow` |
| View Pod logs | `kubectl logs POD_NAME -n wisecow` |
| View Service | `kubectl get svc -n wisecow` |
| View Ingress | `kubectl get ingress -n wisecow` |
| View Ingress controller logs | `kubectl logs deployment/nginx-ingress-controller -n nginx-ingress` |
| View certificates | `kubectl get certificate -n wisecow` |
| View challenges | `kubectl get challenges -n wisecow` |
| Check rollout | `kubectl rollout status deployment/wisecow-deployment -n wisecow` |
| Roll back deployment | `kubectl rollout undo deployment/wisecow-deployment -n wisecow` |

---

# 14. Screenshots and Evidence

Add actual screenshots from your implementation to the repository so that the assessment reviewer can verify the completed work.

Create the screenshot directory:

```bash
mkdir -p docs/screenshots
```

```

### Screenshot 1 – AWS EC2 Instance

Show the running EC2 instance and its instance details.

![AWS EC2 Instance](docs/screenshots/01-aws-ec2-instance.png)

### Screenshot 2 – Docker Image

Show the successful Docker image build and image list.

![Docker Image](docs/screenshots/02-docker-image.png)

### Screenshot 3 – Docker Container

Show the running Wisecow Docker container.

![Docker Container](docs/screenshots/03-docker-container-running.png)

### Screenshot 4 – Docker Hub Repository

Show the published Wisecow Docker image.

![Docker Hub](docs/screenshots/04-docker-hub-repository.png)

### Screenshot 5 – Kind Kubernetes Cluster

Show the Kubernetes cluster and Ready node.

![Kind Cluster](docs/screenshots/05-kind-cluster.png)

### Screenshot 6 – Kubernetes Deployment

Show the two application replicas running successfully.

![Kubernetes Deployment](docs/screenshots/06-kubernetes-deployment.png)

### Screenshot 7 – Kubernetes Pods and Service

Show the Wisecow Pods and ClusterIP Service.

![Kubernetes Pods and Service](docs/screenshots/07-kubernetes-pods-service.png)

### Screenshot 8 – NGINX Ingress Controller

Show the running NGINX Ingress Controller and IngressClass.

![NGINX Ingress](docs/screenshots/08-nginx-ingress-controller.png)

### Screenshot 9 – cert-manager

Show the cert-manager components running.

![cert-manager](docs/screenshots/09-cert-manager-pods.png)

### Screenshot 10 – ClusterIssuer Ready

Show `letsencrypt-prod` with Ready=True.

![ClusterIssuer](docs/screenshots/10-cluster-issuer-ready.png)

### Screenshot 11 – TLS Certificate Ready

Show `wisecow-tls` with Ready=True.

![TLS Certificate](docs/screenshots/11-certificate-ready.png)

### Screenshot 12 – Ingress TLS Configuration

Show the configured hostname and TLS Secret.

![Ingress TLS](docs/screenshots/12-ingress-tls-configuration.png)

### Screenshot 13 – HTTPS Application

Show the Wisecow application accessible through HTTPS in the browser.

![HTTPS Application](docs/screenshots/13-https-application.png)

### Screenshot 14 – GitHub Actions Successful Workflow

Show all CI/CD workflow steps completed successfully.

![GitHub Actions](docs/screenshots/14-github-actions-success.png)

### Screenshot 15 – Docker Hub Updated Image

Show the latest image and commit-specific tag.

![Docker Hub Updated Image](docs/screenshots/15-docker-hub-updated-image.png)

### Screenshot 16 – Kubernetes Continuous Deployment

Show the updated image running in Kubernetes and successful rollout.

![Kubernetes CD](docs/screenshots/16-kubernetes-cd-success.png)

> Replace the screenshot placeholders with your actual screenshots. Keep the filenames consistent with the references above.

---

# 15. Final Project Repository Structure

```text
Wisecow-Kubernetes-Deployment/
│
├── Dockerfile
├── README.md
│
├── k8s/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── cluster-issuer.yaml
│   ├── certificate.yaml
│   └── nginx-values.yaml
│
├── .github/
│   └── workflows/
│       └── ci-cd.yaml
│
└── docs/
    └── screenshots/
        ├── 01-aws-ec2-instance.png
        ├── 02-docker-image.png
        ├── 03-docker-container-running.png
        ├── 04-docker-hub-repository.png
        ├── 05-kind-cluster.png
        ├── 06-kubernetes-deployment.png
        ├── 07-kubernetes-pods-service.png
        ├── 08-nginx-ingress-controller.png
        ├── 09-cert-manager-pods.png
        ├── 10-cluster-issuer-ready.png
        ├── 11-certificate-ready.png
        ├── 12-ingress-tls-configuration.png
        ├── 13-https-application.png
        ├── 14-github-actions-success.png
        ├── 15-docker-hub-updated-image.png
        └── 16-kubernetes-cd-success.png
```

---

# 16. Assessment Requirement Verification

| Problem Statement Requirement | Implementation |
|---|---|
| Containerise Wisecow application | Dockerfile |
| Build Docker image | Docker |
| Deploy application on Kubernetes | Kind |
| Kubernetes Deployment | `deployment.yaml` |
| Kubernetes Service | `service.yaml` |
| External application access | F5 NGINX Ingress Controller |
| Secure TLS communication | cert-manager + Let's Encrypt |
| Automatic Docker image build | GitHub Actions |
| Push image to container registry | Docker Hub |
| Trigger pipeline on code commits | GitHub Actions push trigger |
| Continuous Deployment challenge | Self-hosted runner + `kubectl set image` |
| Verify application deployment | Kubernetes rollout status |

## 17. Final Application URL

**Wisecow Application (HTTPS):**

https://16.59.21.208.nip.io

**GitHub Repository:**

https://github.com/hdarji1912/Wisecow-Kubernetes-Deployment

**Docker Hub Repository:**

https://hub.docker.com/repositories/darjihardik

---

## 18. Conclusion

The Wisecow application was containerised using Docker and deployed successfully on a Kind Kubernetes cluster hosted on AWS EC2.

The application is exposed externally through the F5 NGINX Ingress Controller and secured using HTTPS with Let's Encrypt certificates managed by cert-manager.

A GitHub Actions CI/CD pipeline automates Docker image building, publishing to Docker Hub and deploying updated application versions to Kubernetes using a self-hosted runner.

This implementation demonstrates practical experience with containerisation, Kubernetes orchestration, Helm, Ingress, TLS certificate management, Docker Hub and CI/CD automation.

**End of Problem Statement 1.**
