# Kubernetes Cluster on AWS with Terraform

Infrastructure as Code setup for a Kubernetes cluster on AWS using Terraform.

## Architecture

- **1 Master Node** with Elastic IP (for stable API server certificate)
- **2 Worker Nodes** (configurable via `worker_number` variable)
- All nodes run on Ubuntu with `containerd` runtime
- Kubernetes v1.34 installed via `kubeadm`
- Region: `ap-southeast-1`

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) installed
- AWS credentials configured (`aws configure` or environment variables)
- SSH key pair at `~/.ssh/terraform` and `~/.ssh/terraform.pub`

## Usage

```bash
# Initialize Terraform
terraform init

# Apply infrastructure
terraform apply -auto-approve

# Destroy infrastructure
terraform destroy -auto-approve
```

## Managing Instance State

To stop/restart instances (save costs):
```bash
# Change state to "stopped", "running" in main.tf, then:
terraform apply -auto-approve
```

## Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `instance_type` | `t3.medium` | EC2 instance type |
| `key_name` | `terraform_key` | SSH key pair name |
| `public_key_path` | `~/.ssh/terraform.pub` | Path to SSH public key |
| `worker_number` | `2` | Number of worker nodes |

## Outputs

After `terraform apply`, node IPs are written to `ip.txt`.

## Connecting

```bash
# SSH into master
ssh -i ~/.ssh/terraform ubuntu@<master-elastic-ip>

# SSH into worker
ssh -i ~/.ssh/terraform ubuntu@<worker-public-ip>
```

## Add Worker Node to Cluster

```bash
# SSH into the **master** node and get the join command:
ssh -i ~/.ssh/terraform ubuntu@<master-elastic-ip>
cat join.sh
```


```bash
# SSH into the **worker** node and run the join command:
ssh -i ~/.ssh/terraform ubuntu@<worker-public-ip>
sudo kubeadm join <master-private-ip>:6443 --token <token> --discovery-token-ca-cert-hash <hash>
```
