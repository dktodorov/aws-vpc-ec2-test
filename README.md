# AWS Infrastructure with Terraform Modules

This Terraform configuration creates an AWS Infrastructure

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                                    VPC                                       │
│                              (10.0.0.0/16)                                   │
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────────────┐│
│  │                        Internet Gateway                                  ││
│  └─────────────────────────────────────────────────────────────────────────┘│
│                                    │                                         │
│         ┌──────────────────────────┼──────────────────────────┐             │
│         │                          │                          │             │
│  ┌──────▼──────┐           ┌───────▼──────┐           ┌───────▼──────┐      │
│  │   Public    │           │    Public    │           │    Public    │      │
│  │  Subnet 1   │           │   Subnet 2   │           │   Subnet 3   │      │
│  │  (AZ-1)     │           │   (AZ-2)     │           │   (AZ-3)     │      │
│  │ 10.0.0.0/20 │           │ 10.0.16.0/20 │           │ 10.0.32.0/20 │      │
│  │             │           │              │           │              │      │
│  │ ┌─────────┐ │           │              │           │              │      │
│  │ │  ASG    │◄──── All traffic from allowed_ip (1.1.1.1/32)         │      │
│  │ │Public VM│◄──── Session Manager       |           |              │      │
│  │ └────┬────┘ │           │              │           │              │      │
│  │      │      │           │              │           │              │      │
│  │ ┌────▼────┐ │           │              │           │              │      │
│  │ │NAT GW   │ │           │              │           │              │      │
│  │ └────┬────┘ │           │              │           │              │      │
│  └──────┼──────┘           └──────────────┘           └──────────────┘      │
│         │                                                                   │
│         │ (NAT)                                                             │
│         │                                                                   │
│  ┌──────▼──────┐           ┌──────────────┐           ┌──────────────┐      │
│  │   Private   │           │   Private    │           │   Private    │      │
│  │  Subnet 1   │           │   Subnet 2   │           │   Subnet 3   │      │
│  │   (AZ-1)    │           │   (AZ-2)     │           │   (AZ-3)     │      │
│  │ 10.0.48.0/20│           │ 10.0.64.0/20 │           │ 10.0.80.0/20 │      │
│  │             │           │              │           │              │      │
│  │ ┌─────────┐ │           │              │           │              │      │
│  │ │  ASG    │◄──── All Traffic from Public VM only   |              │      │
│  │ │PrivateVM│◄──── Session Manager       |           |              │      │
│  │ └─────────┘ │           │              │           │              │      │
│  │             │           │              │           │              │      │
│  │ VPC Endpoints:          │              │           │              │      │
│  │ - ssm                   │              │           │              │      │
│  │ - ssmmessages           │              │           │              │      │
│  │ - ec2messages           │              │           │              │      │
│  └─────────────┘           └──────────────┘           └──────────────┘      │
│                                                                              │
└──────────────────────────────────────────────────────────────────────────────┘
```

## Module Structure

```
.
├── main.tf                    # Root module - orchestrates all modules
├── variables.tf               # Root variables
├── outputs.tf                 # Root outputs
├── terraform.tfvars           # Default variable values
├── terraform.tfvars.example   # Example variable values
├── .gitignore                 # Git ignore file (ignores .terraform*, *.pem)
├── README.md                  # This file
└── modules/
    ├── vpc/                   # VPC module
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── public-vm/             # Public VM module with ASG
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── private-vm/            # Private VM module with ASG
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

## Components

### Root Module
- **SSH Key Pair**: Auto-generated RSA 4096-bit key pair
  - Public key uploaded to AWS
  - Private key saved locally as `<project_name>-key.pem`
  - Private key also stored in Terraform state (sensitive)

### VPC Module (`modules/vpc`)
- **VPC**: 10.0.0.0/16 CIDR block
- **Public Subnets**: 3 subnets (one per AZ) with direct internet access via Internet Gateway
- **Private Subnets**: 3 subnets (one per AZ) with internet access via NAT Gateway
- **Internet Gateway**: For public subnet internet access
- **NAT Gateway**: For private subnet outbound internet access
- **VPC Endpoints**: SSM, SSM Messages, EC2 Messages (for Session Manager in private subnet)

### Public VM Module (`modules/public-vm`)
- **Auto Scaling Group**: Maintains 1 Ubuntu 24.04 instance with EC2 health checks
- **Launch Template**: Defines instance configuration with user data for EIP association
- **Elastic IP**: Persistent public IP that survives instance replacements
- **IAM Role**: With `AmazonSSMManagedInstanceCore` policy for Session Manager + EIP association permissions
- **Security Group**: 
  - Inbound: All traffic from `allowed_ip` only (default: `1.1.1.1/32`)
  - Outbound: All traffic allowed
### Private VM Module (`modules/private-vm`)
- **Auto Scaling Group**: Maintains 1 Ubuntu 24.04 instance with EC2 health checks
- **Launch Template**: Defines instance configuration
- **IAM Role**: With `AmazonSSMManagedInstanceCore` policy for Session Manager
- **Security Group**: 
  - Inbound: All traffic from Public VM security group only
  - Outbound: All traffic allowed (for NAT and VPC endpoints)

## Security Features

### Network Access Controls
- ✅ **Public VM**: All traffic restricted to single IP address (`allowed_ip`)
- ✅ **Private VM**: All traffic restricted to Public VM only (security group reference)
- ✅ **Internet access**: Public VM via IGW, Private VM via NAT Gateway
- ✅ **Persistent IP**: Public VM uses Elastic IP that survives instance replacementsoup reference)
- ✅ **Internet access**: Public VM via IGW, Private VM via NAT Gateway

### Session Manager Benefits
- ✅ **Secure access** without exposing SSH to the internet
- ✅ **Audit logging** via CloudTrail
- ✅ **IAM-based access control**
- ✅ **Encrypted connections** by default
### Auto Scaling Group Benefits
- ✅ **EC2 health checks** automatically replace unhealthy instances
- ✅ **Self-healing** infrastructure
- ✅ **Consistent instance configuration** via Launch Templates
- ✅ **Elastic IP auto-association** with retry logic for seamless instance replacement
- ✅ **Consistent instance configuration** via Launch Templates

## Prerequisites

1. [Terraform](https://www.terraform.io/downloads.html) >= 1.0
2. [AWS CLI](https://aws.amazon.com/cli/) configured with appropriate credentials
3. [Session Manager Plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) for AWS CLI (optional)

## Usage

### 1. Configure Variables

Edit `terraform.tfvars` to customize your deployment:

```hcl
aws_region    = "us-east-1"
project_name  = "terraform-vpc"
vpc_cidr      = "10.0.0.0/16"
allowed_ip    = "1.1.1.1/32"  # Change to your IP address
instance_type = "t3.micro"
```

### 2. Deploy

```bash
# Initialize Terraform
terraform init

# Preview changes
terraform plan

# Apply configuration
terraform apply
### 3. Connect to VMs

After deployment, the SSH private key is automatically saved to `terraform-vpc-key.pem`.
The Public VM has a permanent Elastic IP shown in the outputs.

**Option A: SSH (from allowed IP)**
```bash
# The Public VM Elastic IP is shown in terraform output
terraform output public_vm_elastic_ip

# Connect to Public VM
ssh -i terraform-vpc-key.pem ubuntu@<public_vm_elastic_ip>

# Get Private VM IP  
aws ec2 describe-instances --filters "Name=tag:Name,Values=terraform-vpc-private-vm" "Name=instance-state-name,Values=running" --query "Reservations[].Instances[].PrivateIpAddress" --output text

# Connect to Private VM (via Public VM as jump host)
ssh -i terraform-vpc-key.pem -J ubuntu@<public_vm_elastic_ip> ubuntu@<private_vm_private_ip>
```onnect to Private VM (via Public VM as jump host)
ssh -i terraform-vpc-key.pem -J ubuntu@<public_vm_public_ip> ubuntu@<private_vm_private_ip>
```

**Option B: Session Manager**
Or use the AWS Console:
1. Go to EC2 → Instances
2. Select your instance
3. Click "Connect" → "Session Manager" → "Connect"

### 4. Cleanup

```bash
terraform destroy
## Variables

| Name | Description | Default |
|------|-------------|---------|
| `aws_region` | AWS region to deploy resources | `us-east-1` |
| `project_name` | Project name prefix for resources | `terraform-vpc` |
| `vpc_cidr` | CIDR block for the VPC | `10.0.0.0/16` |
| `allowed_ip` | IP address allowed to access the public VM | `1.1.1.1/32` |
| `instance_type` | EC2 instance type | `t3.micro` |

## Outputs

| Name | Description |
|------|-------------|
| `vpc_id` | VPC ID |
| `public_subnet_ids` | List of public subnet IDs |
| `private_subnet_ids` | List of private subnet IDs |
| `nat_gateway_ip` | NAT Gateway Elastic IP |
| `ssh_key_name` | Name of the SSH key pair in AWS |
| `ssh_private_key_file` | Path to the local private key file |
| `ssh_private_key` | Private key PEM content (sensitive) |
| `public_vm_elastic_ip` | Public VM Elastic IP (persists across replacements) |
| `public_vm_asg_name` | Public VM Auto Scaling Group name |
| `public_vm_security_group_id` | Public VM Security Group ID |
| `public_vm_iam_role_arn` | Public VM IAM Role ARN |
| `private_vm_asg_name` | Private VM Auto Scaling Group name |
| `private_vm_security_group_id` | Private VM Security Group ID |
## Cost Considerations

- **NAT Gateway**: Hourly charges + data processing fees
- **VPC Endpoints**: Hourly charges per endpoint (3 endpoints for Session Manager)
- **EC2 instances**: t3.micro may be free tier eligible
- **Elastic IPs**: Free when attached to running instance (2 EIPs: NAT Gateway + Public VM)
- **NAT Gateway**: Hourly charges + data processing fees
- **VPC Endpoints**: Hourly charges per endpoint (3 endpoints for Session Manager)
- **EC2 instances**: t3.micro may be free tier eligible
- **Elastic IP**: Free when attached to running instance
