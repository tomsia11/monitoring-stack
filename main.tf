terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
  }
}

provider "docker" {
  host = "unix:///var/run/docker.sock"
}

resource "docker_network" "monitoring" {
  name   = "monitoring"
  driver = "bridge"
}

resource "docker_volume" "prometheus_data" {
  name = "prometheus-data"
}

resource "docker_volume" "grafana_data" {
  name = "grafana-data"
}

# Pulls the image
resource "docker_image" "prometheus" {
  name         = "prom/prometheus:v3.5.0"
  keep_locally = true
}

resource "docker_image" "grafana" {
  name         = "grafana/grafana:13.3-slim"
  keep_locally = true
}

# Create a container
resource "docker_container" "prometheus" {
  name     = "prometheus"
  image    = docker_image.prometheus.image_id
  must_run = true
  restart  = "unless-stopped"
  command  = ["--config.file=/etc/prometheus/prometheus.yml", "--storage.tsdb.retention.time=15d"]
  ports {
    internal = "9090"
    external = "9090"
  }
  volumes {
    volume_name    = docker_volume.prometheus_data.name
    container_path = "/prometheus"
  }
  volumes {
    host_path      = abspath("${path.module}/prometheus/prometheus.yml")
    volume_name    = docker_volume.prometheus_data.name
    container_path = "/etc/prometheus/prometheus.yml"
    read_only      = true
  }
  networks_advanced {
    name = docker_network.monitoring.name
  }
}

resource "docker_container" "grafana" {
  name     = "grafana"
  image    = docker_image.grafana.image_id
  must_run = true
  restart  = "unless-stopped"
  env      = ["GF_SECURITY_ADMIN_USER=admin"]
  ports {
    internal = "3000"
    external = "3000"
  }
  volumes {
    volume_name    = docker_volume.grafana_data.name
    container_path = "/grafana"
  }
  networks_advanced {
    name = docker_network.monitoring.name
  }
}