# DevOps Project: IAC, Pizza Ordering and Observability on AWS

> **Project Walkthrough Video:** [Watch the full walkthrough here](https://cap.link/cwcdbbetzgpqjfx)

This repository contains a full DevOps project I built to demonstrate my skills with Terraform, Prometheus, and Alertmanager. I am an AWS Certified Cloud Practitioner and will be taking the Terraform Certified Associate and AWS Certified Solutions Architect certifications soon.

The project deploys an EC2 instance, bootstraps it post-launch with a basic Flask pizza ordering app (as the main application), and runs an observability stack (Prometheus, Grafana, Alertmanager) to monitor and alert on system behavior.

The goal is to demonstrate practical skills across provisioning, automation, monitoring, and troubleshooting in a real cloud web application setup.

DISCLAIMER: This repo was originally part of a DevOps course from https://github.com/techiescamp/. I give them credit where due, but I also expanded on it a lot to showcase my learning.

## What the Pizza App Does

The demo app is intentionally simple and provides an API, similar in kind (but not scale) to many prod API services running on an EC2 box:

- exposes a menu endpoint
- accepts pizza orders
- stores orders in memory
- returns basic order stats

It is used as a lightweight service to generate traffic and make monitoring/alerting easier to demonstrate.

## Why These Tools Are Included

- **Terraform**: defines EC2 and security group resources as code (IAC) so setup is repeatable and version-controlled.
- **Prometheus**: scrapes metrics (host/container targets), stores time series data, and evaluates alert rules.
- **Grafana**: visualizes metrics from Prometheus through dashboards for easier analysis.
- **Alertmanager**: receives firing alerts from Prometheus and routes notifications to configured receivers (email/Slack).

## Repository Structure (this module)

- `terraform-aws/prometheus-stack/`: Terraform root directory (run `terraform init/plan/apply` here); wires AWS provider, EC2, security group module, and optional ALB.
- `terraform-aws/modules/ec2/`: EC2 module and `user-data.sh` bootstrap script that installs dependencies and deploys the Flask demo app on the instance.
- `terraform-aws/modules/security-group/`: reusable ingress/egress security group rules used by the Terraform stack.
- `terraform-aws/vars/ec2.tfvars`: environment-specific values (region, subnet, ports, key pair, ALB toggles, and related settings) to edit before apply.
- `prometheus/` and `alertmanager/`: Prometheus scrape config, alert rules, targets, and Alertmanager routing config for observability.
- `docker-compose.yml` and `Makefile`: local commands to run/update the observability stack and refresh target discovery when your public IP changes.

## Prerequisites

Install locally:

- Terraform
- AWS CLI
- Git
- SSH client

Configure AWS credentials/profile and verify access:

```bash
aws sts get-caller-identity
```

## Clone, Setup, and Run

1) Clone the repository

```bash
git clone <url-of-this-repo>
cd terraform-prometheus-stack/terraform-aws/prometheus-stack
```

2) Update Terraform variables

Edit `../vars/ec2.tfvars` and set at least:

- `region`
- `ami_id`
- `instance_type`
- `key_name` (you may need to create this if you haven't already got one)
- `instance_count` (set this to `2` for two EC2 targets behind ALB)
- `vpc_id`
- `subnet_ids` (use at least two subnets in different AZs to spread instances)
- ingress ports you want open (for example: `22, 3000, 5000, 9090, 9093, 9100, 5000`)

Optional ALB variables:

- `create_alb` (set to `true` to create an ALB)
- `alb_subnet_ids` (must be at least two public subnets in different AZs)
- `alb_target_port` (defaults to the Flask app port `5000`)

3) Deploy infrastructure

```bash
terraform init
terraform validate
terraform plan --var-file=../vars/ec2.tfvars
terraform apply --var-file=../vars/ec2.tfvars
```

4) If you changed `user-data.sh` at all after creating the infra, recreate the instance

```bash
terraform apply --var-file=../vars/ec2.tfvars -replace="module.ec2.aws_instance.ec2_instance[0]"
```

5) SSH to the instance (Amazon Linux typically uses `ec2-user`)

```bash
ssh -i ./<your-key-file-name>.pem ec2-user@<EC2_PUBLIC_IP>
```

6) Install Git and Make on the instance

```bash
sudo dnf install -y git make || sudo yum install -y git make
```

7) Clone this repo into the EC2 instance

```bash
git clone <url-of-this-repo>
cd terraform-prometheus-stack/terraform-aws/prometheus-stack
```

8) Run make

```bash
make all
```

9) Bring up the observability containers

```bash
sudo docker compose up -d
```

If you hit Docker socket permission errors after first login, reconnect SSH or run `newgrp docker`.

## Optional: Enable ALB for the Flask App

If you want two EC2 instances in different AZs and ALB routing traffic to both:

1) In `../vars/ec2.tfvars` set:

```hcl
instance_count   = 2
subnet_ids       = ["subnet-aaaa1111", "subnet-bbbb2222"]
create_alb      = true
alb_internal    = false
alb_target_port = 5000
alb_subnet_ids  = ["subnet-aaaa1111", "subnet-bbbb2222"]
```

2) Apply Terraform again:

```bash
terraform apply --var-file=../vars/ec2.tfvars
```

3) Get the ALB DNS name:

```bash
terraform output alb_dns_name
terraform output app_url
terraform output instance_public_ip
```

4) Browse to the app URL:

```bash
terraform output -raw app_url
```

ALB automatically health-checks `/health` and routes only to healthy instance targets in the target group.

## Access Endpoints

- Prometheus: `http://<EC2_PUBLIC_IP>:9090`
- Grafana: `http://<EC2_PUBLIC_IP>:3000`
- Alertmanager: `http://<EC2_PUBLIC_IP>:9093`
- Flask app without ALB: `http://<EC2_PUBLIC_IP>:5000`
- Flask app with ALB enabled: `terraform output app_url`

## Validate and Test Alerts

On EC2:

```bash
curl http://localhost:5000/health
docker compose ps
```

In Prometheus:

- check `Status -> Targets`
- check `Alerts`

Trigger a quick test alert by stopping node-exporter:

```bash
docker compose stop node-exporter
```

Start it again:

```bash
docker compose start node-exporter
```

## Alerting Note

Update placeholder notification values in `../alertmanager/alertmanager.yml` (email/Slack settings) if you want to receive alerts. Otherwise alerts may fire in Prometheus but notifications will not be delivered.

## Cleanup

Destroy all AWS resources when finished otherwise you will get a *SURPRISE BILL*

```bash
terraform destroy --var-file=../vars/ec2.tfvars
```
