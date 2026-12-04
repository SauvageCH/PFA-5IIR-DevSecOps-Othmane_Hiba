output "cloud_network" {
  description = "Nom du reseau Cloud"
  value       = docker_network.cloud.name
}

output "onprem_network" {
  description = "Nom du reseau On-Premise"
  value       = docker_network.onprem.name
}

output "monitoring_network" {
  description = "Nom du reseau Monitoring"
  value       = docker_network.monitoring.name
}
