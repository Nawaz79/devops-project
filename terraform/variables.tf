variable "aws_region" {
  description = "AWS region for the deployment."
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Short project identifier."
  type        = string
  default     = "devops-flask"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "instance_type" {
  description = "Choose an instance type eligible for your account's current Free Tier/credits."
  type        = string
  default     = "t3.micro"
}

variable "ssh_cidr" {
  description = "Your public IP in CIDR format for optional SSH access. Leave empty to disable SSH ingress."
  type        = string
  default     = ""
}

variable "public_key" {
  description = "Optional SSH public key contents. Leave empty to use SSM Session Manager only."
  type        = string
  default     = ""
}
