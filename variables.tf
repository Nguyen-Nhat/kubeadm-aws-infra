variable "instance_type" {
  default = "t3.medium"
}

variable "key_name" {
  default = "terraform_key"
}

variable "public_key_path" {
  default = "~/.ssh/terraform.pub"
}

variable "worker_number" {
  default = 2
}

variable "cluster_state" {
  default = "running"
}