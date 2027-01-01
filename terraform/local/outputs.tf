output "app_url" {
  description = "Open this in the browser"
  value       = "http://localhost:${var.app_port}"
}

output "containers" {
  description = "Containers managed by Terraform"
  value = [
    docker_container.mysql.name,
    docker_container.backend.name,
    docker_container.frontend.name,
  ]
}
