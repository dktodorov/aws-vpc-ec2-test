#------------------------------------------------------------------------------
# VPC Outputs
#------------------------------------------------------------------------------
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "nat_gateway_ip" {
  description = "Elastic IP of the NAT Gateway"
  value       = module.vpc.nat_gateway_ip
}

#------------------------------------------------------------------------------
# SSH Key Outputs
#------------------------------------------------------------------------------
output "ssh_key_name" {
  description = "Name of the SSH key pair"
  value       = aws_key_pair.main.key_name
}

output "ssh_private_key_file" {
  description = "Path to the private key file"
  value       = local_file.private_key.filename
}

output "ssh_private_key" {
  description = "Private key PEM content (sensitive)"
  value       = tls_private_key.ssh.private_key_pem
  sensitive   = true
}

#------------------------------------------------------------------------------
# Public VM Outputs
#------------------------------------------------------------------------------
output "public_vm_elastic_ip" {
  description = "Elastic IP of the public VM (persists across replacements)"
  value       = module.public_vm.elastic_ip
}

output "public_vm_asg_name" {
  description = "Name of the public VM Auto Scaling Group"
  value       = module.public_vm.autoscaling_group_name
}

output "public_vm_security_group_id" {
  description = "Security group ID of the public VM"
  value       = module.public_vm.security_group_id
}

output "public_vm_iam_role_arn" {
  description = "IAM role ARN of the public VM"
  value       = module.public_vm.iam_role_arn
}

#------------------------------------------------------------------------------
# Private VM Outputs
#------------------------------------------------------------------------------
output "private_vm_asg_name" {
  description = "Name of the private VM Auto Scaling Group"
  value       = module.private_vm.autoscaling_group_name
}

output "private_vm_security_group_id" {
  description = "Security group ID of the private VM"
  value       = module.private_vm.security_group_id
}

output "private_vm_iam_role_arn" {
  description = "IAM role ARN of the private VM"
  value       = module.private_vm.iam_role_arn
}
