# Deploys the images built by CI (MySQL + backend + frontend) on this computer.

resource "random_password" "db" {
  length  = 24
  special = false
}

resource "random_password" "jwt" {
  length  = 48
  special = false
}

# The registry lookup makes "terraform apply" notice a newly pushed image.
data "docker_registry_image" "app" {
  for_each = toset(["backend", "frontend"])
  name     = "${var.image_namespace}/helplink-${each.key}:${var.image_tag}"
}

resource "docker_image" "app" {
  for_each      = data.docker_registry_image.app
  name          = each.value.name
  pull_triggers = [each.value.sha256_digest]
  keep_locally  = true
}

resource "docker_image" "mysql" {
  name         = "mysql:8.0"
  keep_locally = true
}

resource "docker_network" "helplink" {
  name = "helplink-tf"
}

resource "docker_volume" "mysql" {
  name = "helplink-tf-mysql"
}

resource "docker_container" "mysql" {
  name         = "helplink-tf-mysql"
  image        = docker_image.mysql.image_id
  restart      = "unless-stopped"
  wait         = true
  wait_timeout = 180

  env = [
    "MYSQL_ROOT_PASSWORD=${random_password.db.result}",
    "MYSQL_ROOT_HOST=%",
    "MYSQL_DATABASE=helplink_db",
  ]

  networks_advanced {
    name    = docker_network.helplink.name
    aliases = ["mysql"]
  }

  volumes {
    volume_name    = docker_volume.mysql.name
    container_path = "/var/lib/mysql"
  }

  upload {
    content = file("${path.module}/../../backend/database/schema.sql")
    file    = "/docker-entrypoint-initdb.d/01-schema.sql"
  }

  # TCP (not the socket) so this only passes after first-run initialisation has finished.
  healthcheck {
    test         = ["CMD-SHELL", "mysqladmin ping -h 127.0.0.1 -uroot -p$MYSQL_ROOT_PASSWORD --silent"]
    interval     = "5s"
    timeout      = "5s"
    retries      = 20
    start_period = "30s"
  }
}

resource "docker_container" "backend" {
  name    = "helplink-tf-backend"
  image   = docker_image.app["backend"].image_id
  restart = "unless-stopped"

  env = [
    "NODE_ENV=production",
    "PORT=5000",
    "DB_HOST=mysql",
    "DB_PORT=3306",
    "DB_USER=root",
    "DB_PASSWORD=${random_password.db.result}",
    "DB_NAME=helplink_db",
    "JWT_SECRET=${random_password.jwt.result}",
    "FRONTEND_URL=http://localhost:${var.app_port}",
  ]

  networks_advanced {
    name    = docker_network.helplink.name
    aliases = ["backend"]
  }

  depends_on = [docker_container.mysql]
}

resource "docker_container" "frontend" {
  name    = "helplink-tf-frontend"
  image   = docker_image.app["frontend"].image_id
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.helplink.name
    aliases = ["frontend"]
  }

  ports {
    internal = 80
    external = var.app_port
  }

  depends_on = [docker_container.backend]
}
