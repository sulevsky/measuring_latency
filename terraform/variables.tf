variable "instance_type" {
  default = "t3.medium"
}

variable "public_key_path" {
  description = "Path to SSH public key"
}

# Server configuration
variable "server_region" {
  default = "us-east-1"
}

variable "server_az" {
  description = "Availability zone for server (e.g., us-east-1a). Leave empty for default."
  default     = ""
}

# Client configuration
variable "client_region" {
  default = "us-east-1"
}

variable "client_az" {
  description = "Availability zone for client (e.g., us-east-2a). Leave empty for default."
  default     = ""
}
