output "security_group_id" {
  description = "Security group ID of the private VM"
  value       = aws_security_group.private_vm.id
}

output "iam_role_arn" {
  description = "IAM role ARN of the private VM"
  value       = aws_iam_role.private_vm.arn
}

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.private_vm.name
}

output "launch_template_id" {
  description = "ID of the Launch Template"
  value       = aws_launch_template.private_vm.id
}

output "ubuntu_ami_id" {
  description = "Ubuntu 24.04 AMI ID used"
  value       = data.aws_ami.ubuntu.id
}
