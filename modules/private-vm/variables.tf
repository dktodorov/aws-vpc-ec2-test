variable "project_name" {
  description = "Project name to be used as prefix for all resources"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs of the private subnets"
  type        = list(string)
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "public_vm_security_group_id" {
  description = "Security group ID of the public VM to allow access from"
  type        = string
}

variable "key_name" {
  description = "Name of the SSH key pair to use"
  type        = string
}
