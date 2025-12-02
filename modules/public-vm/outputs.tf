output "security_group_id" {
  description = "Security group ID of the public VM"
  value       = aws_security_group.public_vm.id
}

output "iam_role_arn" {
  description = "IAM role ARN of the public VM"
  value       = aws_iam_role.public_vm.arn
}

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.public_vm.name
}

output "launch_template_id" {
  description = "ID of the Launch Template"
  value       = aws_launch_template.public_vm.id
}

output "ubuntu_ami_id" {
  description = "Ubuntu 24.04 AMI ID used"
  value       = data.aws_ami.ubuntu.id
}

output "elastic_ip" {
  description = "Elastic IP address of the public VM (persists across replacements)"
  value       = aws_eip.public_vm.public_ip
}

output "elastic_ip_allocation_id" {
  description = "Allocation ID of the Elastic IP"
  value       = aws_eip.public_vm.id
}
