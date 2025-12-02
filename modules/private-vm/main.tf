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
resource "aws_iam_role" "private_vm" {
  name = "${var.project_name}-private-vm-role"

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
    Name = "${var.project_name}-private-vm-role"
  }
}

resource "aws_iam_role_policy_attachment" "private_vm_ssm" {
  role       = aws_iam_role.private_vm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "private_vm" {
  name = "${var.project_name}-private-vm-profile"
  role = aws_iam_role.private_vm.name
}

#------------------------------------------------------------------------------
# Security Group for Private VM
#------------------------------------------------------------------------------
resource "aws_security_group" "private_vm" {
  name        = "${var.project_name}-private-vm-sg"
  description = "Security group for private VM"
  vpc_id      = var.vpc_id

  # Allow access from public VM only
  ingress {
    description     = "Allow all from public VM"
    from_port       = 0
    to_port         = 0
    protocol        = "-1"
    security_groups = [var.public_vm_security_group_id]
  }

  # Allow all outbound traffic for internet access via NAT
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-private-vm-sg"
  }
}

#------------------------------------------------------------------------------
# Launch Template for Private VM
#------------------------------------------------------------------------------
resource "aws_launch_template" "private_vm" {
  name_prefix   = "${var.project_name}-private-vm-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  key_name      = var.key_name

  iam_instance_profile {
    arn = aws_iam_instance_profile.private_vm.arn
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.private_vm.id]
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

  # User data script to install AWS CLI
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -e
    
    # Update package list and install AWS CLI
    apt-get update -y
    apt-get install -y awscli
    
    echo "AWS CLI installation complete"
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.project_name}-private-vm"
    }
  }

  tags = {
    Name = "${var.project_name}-private-vm-lt"
  }
}

#------------------------------------------------------------------------------
# Auto Scaling Group for Private VM
#------------------------------------------------------------------------------
resource "aws_autoscaling_group" "private_vm" {
  name                = "${var.project_name}-private-vm-asg"
  desired_capacity    = 1
  max_size            = 1
  min_size            = 1
  vpc_zone_identifier = var.private_subnet_ids
  health_check_type   = "EC2"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.private_vm.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-private-vm"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}
