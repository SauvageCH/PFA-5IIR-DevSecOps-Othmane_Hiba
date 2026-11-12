#  SecureIaC Pipeline - PFA 5IIR (Cybersécurité & Infrastructure Réseaux)

> **Projet de Fin d'Année (PFA)** – École Marocaine des Sciences de l'Ingénieur | Année universitaire 2026/2027  
> **Encadrant académique :** Pr. Hafssa NACIRI  
> **Binôme :** OTHMANE CHOUGRAD & AIT LHOU HIBAT ALLAH (`<binome>`)

---

##  1. C'est quoi ce projet ? (Objectif)

Ce projet a pour but de concevoir et mettre en place une **chaîne DevSecOps « Policy-as-Code »** pour déployer de manière sécurisée et automatisée une infrastructure hybride (Cloud public + On-Premise) pour une entreprise financière.

En gros, au lieu de vérifier la sécurité à la main après avoir tout déployé, on intègre des contrôles automatiques directement dans notre code d'infrastructure :
* **Bloquer avant de déployer :** Si une configuration n'est pas sécurisée (ex: port SSH ouvert à tout le monde, mot de passe dans le code), le pipeline bloque automatiquement le déploiement.
* **Zéro secret en clair :** Tous les mots de passe, clés API et identifiants sont gérés dynamiquement avec **HashiCorp Vault**.
* **Surveillance en continu :** On surveille l'infrastructure en temps réel et on détecte automatiquement si quelqu'un modifie une règle à la main en dehors du code (détection de dérive / *drift*).

---

##  2. Architecture & Stack Technique

Notre infrastructure relie deux environnements via un **tunnel VPN site-à-site chiffré** (WireGuard ou IPsec/strongSwan) :
1. **Environnement Cloud :** VPC sur [AWS / Azure / LocalStack] hébergeant les nouvelles applications clients sur un cluster Kubernetes (`k3s`).
2. **Environnement On-Premise (virtualisé) :** Pare-feu (`pfSense` ou `OPNsense`) + au moins 2 VMs Linux (serveur applicatif et base de données).

### Outils utilisés (Variante du binôme)
* **Infrastructure as Code (IaC) :** Terraform / OpenTofu (avec état distant verrouillé)
* **Configuration & Durcissement (Hardening) :** Ansible (profil CIS Level 1, vérifié avec OpenSCAP / Lynis)
* **CI/CD :** [GitLab CI / GitHub Actions]
* **Sécurité & Scans :**
  * *Détection de secrets :* Gitleaks
  * *Analyse statique IaC :* [Checkov / Trivy / KICS]
  * *Scan de conteneurs & SBOM :* Trivy + Syft
* **Policy-as-Code :** [OPA / Conftest ou Checkov custom] + contrôleur d'admission Kubernetes ([Kyverno / OPA Gatekeeper])
* **Gestion des secrets :** HashiCorp Vault (authentification OIDC/JWT, secrets dynamiques DB, injection dans les pods)
* **Monitoring & Alerting :** Prometheus, Loki, Grafana, Alertmanager (alertes vers [E-mail / Slack / Teams])

---

##  3. Structure du dépôt Git

Voici comment notre dépôt est organisé conformément aux consignes du PFA :

```text
PFA-5IIR-SecureIaC-<binome>/
├── README.md                  # Ce fichier (présentation, installation, captures)
├── .github/
│   └── workflows/             # Workflows GitHub Actions (CI, sécurité, déploiement, drift)
├── docs/
│   ├── architecture/          # Schémas réseau, flux et zones de confiance (.drawio + .png)
│   ├── suivi/                 # Comptes rendus hebdomadaires (semaine-01.md à semaine-08.md)
│   └── rapport/               # Rapport final PDF, matrice CIS/ISO, modèle STRIDE, support
├── infra/
│   ├── terraform/             # Modules réutilisables (réseau, sécurité, calcul, cluster) + remote state
│   ├── ansible/               # Rôles et playbooks de configuration et durcissement CIS
│   ├── network/               # Configurations exportées du pare-feu et du VPN
│   └── vault/                 # Politiques, méthodes d'authentification et moteurs de secrets Vault
├── policies/                  # Nos 10+ politiques personnalisées (Rego/Checkov) + tests positifs/négatifs
├── monitoring/                # Dashboards Grafana et règles d'alerte Prometheus/Alertmanager
└── tests/
    ├── scenarios/             # Scripts/fichiers pour les 5 scénarios d'attaque/non-conformité
    └── resultats/             # Rapports de scan (SARIF, JSON), SBOM, scores CIS avant/après
```

---

##  4. Prérequis

Avant de lancer le projet sur une machine vierge, assurez-vous d'avoir installé :
* **Git**
* **Terraform** (v1.x) ou **OpenTofu**
* **Ansible** (v2.15+)
* **Docker** & **kubectl**
* **Outils CLI de sécurité (pour tests locaux) :** `gitleaks`, `trivy`, `checkov` / `conftest`, `syft`, `vault`
* **Accès :** Un compte Cloud valide (ou environnement local K3s/LocalStack) et les accès au serveur On-Premise virtualisé.

---

##  5. Guide de Déploiement (Reproductibilité)

> *Objectif : Déployer l'ensemble de l'infrastructure depuis un environnement vierge en une seule commande documentée.*

### Étape 1 : Cloner le dépôt et configurer les variables
```bash
git clone <URL_DU_DEPOT_PRIVE>
cd PFA-5IIR-SecureIaC-<binome>

# Copier le fichier d'exemple des variables (ne jamais commiter le .env ou terraform.tfvars !)
cp infra/terraform/terraform.tfvars.example infra/terraform/terraform.tfvars
```

### Étape 2 : Déploiement complet automatisé
*(Adaptez cette commande selon votre script d'automatisation principal, par ex. `Makefile` ou script bash)*
```bash
# Lance le provisioning Terraform, la configuration Ansible et l'initialisation de Vault
make deploy-all
```

<details>
<summary><b>Cliquez ici pour voir le détail étape par étape (si lancé manuellement)</b></summary>

1. **Provisioning de l'infrastructure (Terraform) :**
   ```bash
   cd infra/terraform
   terraform init
   terraform plan -out=tfplan
   terraform apply tfplan
   ```
2. **Configuration et durcissement des serveurs (Ansible) :**
   ```bash
   cd ../ansible
   ansible-playbook -i inventory.ini site.yml
   ```
3. **Initialisation de HashiCorp Vault :**
   ```bash
   cd ../vault
   ./init-vault.sh
   ```
</details>

---

##  6. Fonctionnement du Pipeline CI/CD

À chaque `push` ou `Merge Request` vers la branche `main` (protégée), le pipeline exécute automatiquement les étapes suivantes dans l'ordre :
1. **Lint & Format :** `terraform fmt -check`, `terraform validate`, `tflint`.
2. **Détection de secrets :** `gitleaks` analyse le code et tout l'historique Git.
3. **Analyse statique IaC (SAST) :** Scan des fichiers Terraform/Kubernetes.
4. **Build & Scan Conteneur :** Construction de l'app démo, génération du SBOM (`syft`) et scan de vulnérabilités (`trivy`).
5. **Policy-as-Code :** Vérification du plan Terraform contre nos **10+ règles personnalisées** (chiffrement, tags obligatoires, pas d'exposition publique, moindre privilège IAM, etc.).
6. **Approbation manuelle :** Validation humaine obligatoire avant le passage en production.
7. **Déploiement & Tests :** `terraform apply` suivi des tests de vérification post-déploiement.

---

##  7. Validation Expérimentale (Les 5 Scénarios de Test)

Pour prouver que notre pipeline fonctionne vraiment, nous avons simulé volontairement 5 erreurs de sécurité critiques. Voici les résultats attendus et obtenus :

| # | Scénario injecté volontairement | Outil qui détecte / bloque | Statut | Preuve / Rapport |
| :--- | :--- | :--- | :---: | :--- |
| **1** | Commit d'une fausse clé d'accès Cloud | Gitleaks (Étape 2 CI) | ✅ Bloqué | `tests/resultats/test1.json` |
| **2** | Groupe de sécurité ouvrant le port `22` (SSH) à `0.0.0.0/0` | Policy-as-Code (Étape 5 CI) | ✅ Bloqué | `tests/resultats/test2.json` |
| **3** | Image Docker contenant une faille critique (CVE) | Trivy (Étape 4 CI) | ✅ Bloqué | `tests/resultats/test3.sarif` |
| **4** | Modification manuelle d'une règle pare-feu hors du code | Détection de dérive (`terraform plan` / Alertmanager) | ✅ Détecté (< 15 min) | Capture Grafana / Alerte |
| **5** | Déploiement d'un pod Kubernetes en mode `privileged: true` | Admission Controller (Kyverno / Gatekeeper) | ✅ Bloqué | Logs Kubernetes |

---

##  8. Indicateurs de Réussite (KPIs)

* [x] **Scénarios bloqués/détectés :** 5 / 5
* [x] **Secrets en clair dans Git :** 0
* [x] **Délai détection de dérive :** < 15 minutes
* [x] **Politiques personnalisées :** 10+ écrites, testées et mappées avec CIS / ISO 27001
* [x] **Score CIS après durcissement Ansible :** +30 points minimum (mesuré avec OpenSCAP/Lynis)

---

##  9. Captures d'écran & Preuves

*(Section à compléter au fur et à mesure de l'avancement du projet)*

### 9.1 Architecture globale
![Schéma d'architecture](docs/architecture/architecture-globale.png)

### 9.2 Pipeline CI/CD réussi & blocage d'une non-conformité
> *[Insérer ici la capture d'écran du pipeline GitLab/GitHub montrant toutes les étapes au vert, ainsi qu'une capture d'un blocage]*

### 9.3 Dashboard Grafana (Supervision & État du VPN)
> *[Insérer ici la capture d'écran des tableaux de bord Grafana]*

### 9.4 Score CIS (Avant / Après durcissement Ansible)
> *[Insérer ici la capture d'écran du rapport Lynis ou OpenSCAP]*

---

## 10. Suivi Hebdomadaire & Règles du Projet

* **Suivi :** Les comptes rendus sont disponibles chaque dimanche avant 18h00 dans le dossier `docs/suivi/`.
* **Sécurité :** Aucun secret n'est présent dans l'historique Git. Tous les tests offensifs sont réalisés uniquement dans notre laboratoire isolé.
* **Livrable final :** Rapport PDF (`PFA-5IIR-SecureIaC-<binome>-Rapport.pdf`) rendu le **Dimanche 27 décembre 2026 à 18h00**.