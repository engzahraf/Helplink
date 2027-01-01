variable "app_port" {
  description = "Port on this computer where HelpLink opens"
  type        = number
  default     = 8081

  validation {
    condition     = var.app_port >= 1024 && var.app_port <= 65535
    error_message = "app_port must be between 1024 and 65535."
  }
}

variable "image_namespace" {
  description = "Docker Hub account that the Jenkins CI pipeline pushes to"
  type        = string
  default     = "fatheehazeenath"
}

variable "image_tag" {
  description = "Tag of the HelpLink images to deploy"
  type        = string
  default     = "latest"
}
