package main

import rego.v1

# REGLE 1 : Interdire les conteneurs privilegies
deny contains msg if {
    some name, service in input.services
    service.privileged == true
    msg := sprintf("REGLE 1 : Le service '%s' ne doit pas etre privileged.", [name])
}

# REGLE 2 : Interdire le mode reseau host
deny contains msg if {
    some name, service in input.services
    service.network_mode == "host"
    msg := sprintf("REGLE 2 : Le service '%s' ne doit pas utiliser network_mode host.", [name])
}

# REGLE 3 : Interdire l'ajout de toutes les capacites Linux
deny contains msg if {
    some name, service in input.services
    some capability in object.get(service, "cap_add", [])
    upper(capability) == "ALL"
    msg := sprintf("REGLE 3 : Le service '%s' ne doit pas ajouter ALL.", [name])
}

# REGLE 4 : Interdire le partage du namespace PID de l'hote
deny contains msg if {
    some name, service in input.services
    service.pid == "host"
    msg := sprintf("REGLE 4 : Le service '%s' ne doit pas partager le PID de l'hote.", [name])
}

# REGLE 5 : Interdire les images Docker avec le tag latest
deny contains msg if {
    some name, service in input.services
    image := object.get(service, "image", "")
    is_string(image)
    endswith(image, ":latest")
    msg := sprintf("REGLE 5 : Le service '%s' ne doit pas utiliser latest.", [name])
}

# REGLE 6 : Interdire l'exposition de ports d'administration dangereux
deny contains msg if {
    some name, service in input.services
    some port in object.get(service, "ports", [])
    parts := split(sprintf("%v", [port]), ":")
    count(parts) >= 2
    host_port := trim(parts[count(parts) - 2], " ")
    host_port == "22"
    msg := sprintf("REGLE 6 : Le service '%s' expose le port SSH 22.", [name])
}

deny contains msg if {
    some name, service in input.services
    some port in object.get(service, "ports", [])
    parts := split(sprintf("%v", [port]), ":")
    count(parts) >= 2
    host_port := trim(parts[count(parts) - 2], " ")
    host_port in {"2375", "2376", "3389", "3306", "5432", "6379"}
    msg := sprintf("REGLE 6 : Le service '%s' expose un port sensible : %s.", [name, host_port])
}

# REGLE 7 : Interdire les secrets en clair dans environment
deny contains msg if {
    some name, service in input.services
    some key, value in object.get(service, "environment", {})
    regex.match("(?i).*(password|secret|token|api_key).*", key)
    is_string(value)
    value != ""
    not contains(value, "${")
    msg := sprintf("REGLE 7 : Le service '%s' contient une variable sensible en clair : %s.", [name, key])
}

# REGLE 8 : Exiger une limite memoire
deny contains msg if {
    some name, service in input.services
    object.get(service, "mem_limit", null) == null
    msg := sprintf("REGLE 8 : Le service '%s' doit definir mem_limit.", [name])
}

# REGLE 9 : Exiger une limite CPU
deny contains msg if {
    some name, service in input.services
    object.get(service, "cpus", null) == null
    msg := sprintf("REGLE 9 : Le service '%s' doit definir cpus.", [name])
}

# REGLE 10 : Exiger une politique de redemarrage explicite
deny contains msg if {
    some name, service in input.services
    object.get(service, "restart", "") == ""
    msg := sprintf("REGLE 10 : Le service '%s' doit definir restart.", [name])
}

# REGLE 11 : Exiger no-new-privileges
has_no_new_privileges(service) if {
    some option in object.get(service, "security_opt", [])
    contains(option, "no-new-privileges:true")
}

deny contains msg if {
    some name, service in input.services
    not has_no_new_privileges(service)
    msg := sprintf("REGLE 11 : Le service '%s' doit activer no-new-privileges.", [name])
}

# REGLE 12 : Exiger un systeme de fichiers en lecture seule
deny contains msg if {
    some name, service in input.services
    object.get(service, "read_only", false) != true
    msg := sprintf("REGLE 12 : Le service '%s' doit utiliser read_only: true.", [name])
}
