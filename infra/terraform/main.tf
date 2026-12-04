terraform {
  required_version = ">= 1.5.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = "unix:///var/run/docker.sock"
}

resource "docker_network" "cloud" {
  name            = "${var.project_name}_cloud"
  driver          = "bridge"
  check_duplicate = true
}

resource "docker_network" "onprem" {
  name            = "${var.project_name}_onprem"
  driver          = "bridge"
  internal        = true
  check_duplicate = true
}

resource "docker_network" "monitoring" {
  name            = "${var.project_name}_monitoring"
  driver          = "bridge"
  check_duplicate = true
}
