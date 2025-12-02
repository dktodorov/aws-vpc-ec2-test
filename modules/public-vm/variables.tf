variable "project_name" {
  description = "Project name to be used as prefix for all resources"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "IDs of the public subnets"
  type        = list(string)
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "allowed_ip" {
  description = "IP address allowed to access the public VM"
  type        = string
  default     = "1.1.1.1/32"
}

variable "key_name" {
  description = "Name of the SSH key pair to use"
  type        = string
}
