#------------------------------------------------------------------------------
# Data source for latest Ubuntu 24.04 AMI
#------------------------------------------------------------------------------
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

#------------------------------------------------------------------------------
# IAM Role for Session Manager
#------------------------------------------------------------------------------
resource "aws_iam_role" "public_vm" {
  name = "${var.project_name}-public-vm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-public-vm-role"
  }
}

resource "aws_iam_role_policy_attachment" "public_vm_ssm" {
  role       = aws_iam_role.public_vm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Policy to allow instance to associate Elastic IP
resource "aws_iam_role_policy" "public_vm_eip" {
  name = "${var.project_name}-public-vm-eip-policy"
  role = aws_iam_role.public_vm.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:AssociateAddress",
          "ec2:DescribeAddresses"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "public_vm" {
  name = "${var.project_name}-public-vm-profile"
  role = aws_iam_role.public_vm.name
}

#------------------------------------------------------------------------------
# Security Group for Public VM
#------------------------------------------------------------------------------
resource "aws_security_group" "public_vm" {
  name        = "${var.project_name}-public-vm-sg"
  description = "Security group for public VM"
  vpc_id      = var.vpc_id

  # Allow access from allowed IP only
  ingress {
    description = "Allow all from allowed IP"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.allowed_ip]
  }

  # Allow all outbound traffic for internet access
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-public-vm-sg"
  }
}

#------------------------------------------------------------------------------
# Elastic IP for Public VM (persists across instance replacements)
#------------------------------------------------------------------------------
resource "aws_eip" "public_vm" {
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-public-vm-eip"
  }
}

#------------------------------------------------------------------------------
# Launch Template for Public VM
#------------------------------------------------------------------------------
resource "aws_launch_template" "public_vm" {
  name_prefix   = "${var.project_name}-public-vm-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  key_name      = var.key_name

  iam_instance_profile {
    arn = aws_iam_instance_profile.public_vm.arn
  }

  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.public_vm.id]
  }

  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size = 20
      volume_type = "gp3"
      encrypted   = true
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  # User data script to install AWS CLI and associate EIP on instance startup
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -e
    
    # Install dependencies
    apt-get update -y
    apt-get install -y unzip curl
    
    # Install AWS CLI v2 (official method)
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
    unzip -q /tmp/awscliv2.zip -d /tmp
    /tmp/aws/install
    rm -rf /tmp/awscliv2.zip /tmp/aws
    
    # Configuration
    MAX_RETRIES=30
    RETRY_INTERVAL=10
    ALLOCATION_ID="${aws_eip.public_vm.id}"
    
    # Get instance ID and region from metadata (IMDSv2)
    TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
    INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
    REGION=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/region)
    
    echo "Attempting to associate EIP $ALLOCATION_ID with instance $INSTANCE_ID"
    
    # Retry loop to associate the Elastic IP
    for i in $(seq 1 $MAX_RETRIES); do
      echo "Attempt $i of $MAX_RETRIES..."
      
      if aws ec2 associate-address --instance-id "$INSTANCE_ID" --allocation-id "$ALLOCATION_ID" --region "$REGION" 2>&1; then
        echo "Successfully associated EIP with instance"
        exit 0
      else
        echo "Failed to associate EIP, retrying in $RETRY_INTERVAL seconds..."
        sleep $RETRY_INTERVAL
      fi
    done
    
    echo "ERROR: Failed to associate EIP after $MAX_RETRIES attempts"
    exit 1
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.project_name}-public-vm"
    }
  }

  tags = {
    Name = "${var.project_name}-public-vm-lt"
  }
}

#------------------------------------------------------------------------------
# Auto Scaling Group for Public VM
#------------------------------------------------------------------------------
resource "aws_autoscaling_group" "public_vm" {
  name                = "${var.project_name}-public-vm-asg"
  desired_capacity    = 1
  max_size            = 1
  min_size            = 1
  vpc_zone_identifier = var.public_subnet_ids
  health_check_type   = "EC2"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.public_vm.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-public-vm"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}
