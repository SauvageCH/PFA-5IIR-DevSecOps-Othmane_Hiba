# SecureIaC Pipeline — PFA 5IIR

> **Projet de Fin d'Année (PFA)** — Cybersécurité & Infrastructure Réseaux  
> **École :** École Marocaine des Sciences de l'Ingénieur  
> **Année universitaire :** 2026/2027  
> **Encadrant académique :** Pr. Hafssa NACIRI  
> **Binôme :** OTHMANE CHOUGRAD & AIT LHOU HIBAT ALLAH

---

## 1. Présentation du projet

L'objectif de ce projet est de construire une petite chaîne **DevSecOps / Infrastructure as Code (IaC)** qui vérifie automatiquement la sécurité d'une infrastructure avant son déploiement.

L'idée est simple :

1. Nous écrivons la configuration de l'infrastructure sous forme de fichiers.
2. Nous envoyons le code sur GitHub.
3. GitHub Actions lance automatiquement des contrôles de sécurité.
4. Si une mauvaise configuration est détectée, le pipeline échoue et indique le problème.
5. Nous corrigeons le code, puis nous relançons les contrôles.

Exemples de problèmes que le projet doit détecter :

- Un port d'administration ouvert à tout le monde.
- Un mot de passe ou une clé secrète présent dans le dépôt Git.
- Une image Docker qui contient une vulnérabilité critique.
- Un conteneur configuré avec des privilèges excessifs.
- Une modification manuelle de l'infrastructure qui n'est pas présente dans le code.

**Important :** le projet sera d'abord réalisé dans un laboratoire local gratuit sur Windows 11. Les parties « Cloud » et « On-Premise » seront représentées par des environnements isolés dans Docker. Ce laboratoire permet de tester les principes du projet sans payer un fournisseur Cloud. Il ne constitue pas un véritable Cloud public ni un VPN site-à-site réel.

---

## 2. Outils retenus

Pour éviter d'apprendre trop d'outils à la fois, nous utilisons une seule solution principale par fonction.

| Fonction | Outil retenu | Utilisation |
|---|---|---|
| Gestion du code | **GitHub** | Stocker le projet et suivre les modifications |
| Automatisation CI/CD | **GitHub Actions** | Lancer les vérifications à chaque `push` ou `pull request` |
| Environnement Linux | **WSL2 + Ubuntu** | Installer et utiliser les outils Linux depuis Windows |
| Conteneurs | **Docker Desktop** | Faire fonctionner les services du laboratoire |
| Infrastructure as Code | **Terraform** | Décrire et créer les ressources du laboratoire |
| Configuration des serveurs | **Ansible** | Automatiser la configuration des machines Linux de test |
| Détection de secrets | **Gitleaks** | Repérer les secrets accidentellement ajoutés à Git |
| Analyse Terraform | **Checkov** | Détecter les configurations IaC dangereuses |
| Analyse des configurations | **Trivy** | Analyser les fichiers et les images de conteneurs |
| Règles personnalisées | **OPA / Conftest** | Écrire des règles qui autorisent ou refusent une configuration |
| Secrets de CI/CD | **GitHub Secrets** | Stocker les secrets nécessaires aux workflows GitHub |
| Monitoring | **Prometheus + Grafana** | Collecter et visualiser les métriques |
| Schémas | **diagrams.net (draw.io)** | Dessiner l'architecture et les flux réseau |

### Pourquoi ces outils ?

- **GitHub Actions** est intégré à GitHub : pas besoin d'installer un serveur CI/CD.
- **Terraform** permet de décrire l'infrastructure dans des fichiers faciles à versionner.
- **Docker Desktop** permet de lancer le laboratoire localement sans louer de serveur.
- **Checkov** couvre l'analyse de sécurité des fichiers Terraform.
- **Gitleaks** et **Trivy** couvrent deux besoins différents : les secrets et les vulnérabilités.
- **Conftest** permet d'écrire nos propres règles de sécurité.
- **GitHub Secrets** est plus simple à configurer pour ce laboratoire que HashiCorp Vault.

### Outils volontairement écartés de la première version

| Outil écarté | Choix retenu | Raison |
|---|---|---|
| GitLab CI | GitHub Actions | Le dépôt est déjà sur GitHub |
| OpenTofu | Terraform | Un seul outil IaC à apprendre |
| KICS | Checkov | Éviter plusieurs scanners qui font un travail proche |
| Syft | Trivy | Commencer avec un seul outil pour l'analyse des images et les rapports |
| HashiCorp Vault | GitHub Secrets + variables locales non versionnées | Réduire la complexité du laboratoire |
| Loki + Alertmanager | Prometheus + Grafana | Commencer par un monitoring plus simple |
| Kyverno / OPA Gatekeeper | Conftest | Tester les politiques dans le pipeline sans ajouter Kubernetes dès le début |
| pfSense / OPNsense + WireGuard | Réseaux Docker isolés | Simuler la séparation réseau sans construire un vrai VPN |

Ces choix simplifient la réalisation. Si l'encadrant exige un véritable VPN, Kubernetes, Vault ou un Cloud public, ces éléments devront être ajoutés dans une deuxième version et validés avec lui.

---

## 3. Architecture simplifiée

Le laboratoire repose sur Docker Desktop.

- **Zone simulée Cloud :** un ou plusieurs conteneurs représentant les services hébergés dans le Cloud.
- **Zone simulée On-Premise :** des conteneurs représentant les serveurs internes de l'entreprise.
- **Séparation réseau :** des réseaux Docker distincts pour limiter les communications.
- **Pipeline de sécurité :** GitHub Actions vérifie les fichiers avant toute livraison.

```text
                         Développeur
                              |
                         Git push
                              |
                              v
                    +-------------------+
                    |      GitHub       |
                    |  Dépôt du projet  |
                    +-------------------+
                              |
                              v
                    +-------------------+
                    |  GitHub Actions   |
                    |   Pipeline CI/CD  |
                    +-------------------+
                              |
          +-------------------+-------------------+
          |                   |                   |
          v                   v                   v
      Gitleaks             Checkov             Trivy
   Secrets exposés      Terraform/IaC       Images et fichiers
          |                   |                   |
          +-------------------+-------------------+
                              |
                              v
                       OPA / Conftest
                     Règles personnalisées
                              |
                    Conforme ? Oui / Non
                              |
                              v
                    Laboratoire Docker local
                    +-----------------------+
                    | Zone simulée Cloud    |
                    | Conteneur applicatif  |
                    +-----------------------+
                              |
                       Réseau contrôlé
                              |
                    +-----------------------+
                    | Zone simulée interne  |
                    | Serveur / base de test|
                    +-----------------------+
                              |
                              v
                     Prometheus + Grafana
                       Monitoring local
```

Ce schéma représente le fonctionnement logique. Les communications entre les zones seront définies et testées dans la configuration Docker. Ne pas présenter cette séparation comme un tunnel VPN chiffré.

---

## 4. Organisation du dépôt GitHub

Nous allons conserver une structure claire. Il n'est pas nécessaire de créer tous les fichiers dès le premier jour : les dossiers seront remplis progressivement.

```text
PFA-5IIR-SecureIaC/
│
├── README.md
│
├── .github/
│   └── workflows/
│       └── security-pipeline.yml
│
├── docs/
│   ├── architecture/
│   │   ├── architecture.drawio
│   │   └── architecture.png
│   ├── suivi/
│   │   ├── semaine-01.md
│   │   └── ...
│   └── rapport/
│
├── infra/
│   ├── terraform/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── docker/
│   │   └── docker-compose.yml
│   │
│   └── ansible/
│       ├── inventory.ini
│       └── site.yml
│
├── policies/
│   └── security.rego
│
├── monitoring/
│   ├── prometheus.yml
│   └── docker-compose.yml
│
└── tests/
    ├── scenarios/
    └── resultats/
```

---

## 5. Environnement de travail et installations

### 5.1 Matériel et logiciels

Le projet est prévu pour :

- Windows 11 Pro.
- WSL2 avec Ubuntu.
- Docker Desktop configuré pour utiliser WSL2.
- Un compte GitHub.
- Une connexion Internet pour installer les outils.

Les outils retenus sont gratuits pour un usage local ou disposent d'une offre gratuite adaptée au laboratoire. Les quotas et conditions des services peuvent évoluer. Aucun compte Cloud payant n'est nécessaire pour la première version.

### 5.2 Ordre d'installation

Installe les outils dans cet ordre pour éviter les problèmes de dépendances :

1. **GitHub :** créer le dépôt du projet.
2. **WSL2 + Ubuntu :** disposer d'un terminal Linux.
3. **Docker Desktop :** lancer les conteneurs.
4. **Terraform :** gérer l'infrastructure.
5. **Ansible :** configurer les machines de test.
6. **Gitleaks, Checkov, Trivy et Conftest :** effectuer les contrôles de sécurité.

Ne commence pas par installer tous les outils en même temps. Installe et teste chaque outil avant de passer au suivant.

### 5.3 Vérification des installations

Dans le terminal Ubuntu (WSL2), les commandes de vérification seront :

```bash
git --version
docker --version
terraform --version
ansible --version
gitleaks version
checkov --version
trivy --version
conftest --version
```

Une commande qui affiche une version indique généralement que l'outil est accessible depuis le terminal. Docker Desktop doit également être démarré pour que les commandes Docker fonctionnent.

---

## 6. Réalisation du projet étape par étape

### Étape 1 — Créer le dépôt GitHub

1. Ouvrir GitHub.
2. Créer un nouveau dépôt nommé `PFA-5IIR-SecureIaC`.
3. Choisir un dépôt privé si le projet contient des informations internes au binôme.
4. Ajouter le fichier `README.md`.
5. Créer progressivement les dossiers de la structure présentée dans la section 4.

**Résultat attendu :** le projet est organisé et disponible sur GitHub.

### Étape 2 — Construire le laboratoire Docker

1. Installer Docker Desktop.
2. Vérifier que Docker fonctionne depuis Ubuntu WSL2.
3. Créer les services de test dans `infra/docker/`.
4. Définir des réseaux Docker séparés pour les zones simulées Cloud et On-Premise.
5. Tester les communications autorisées et interdites.

**Résultat attendu :** les services du laboratoire fonctionnent localement et la séparation réseau est documentée.

### Étape 3 — Décrire l'infrastructure avec Terraform

1. Créer les fichiers Terraform dans `infra/terraform/`.
2. Déclarer les ressources nécessaires au laboratoire.
3. Initialiser Terraform.
4. Vérifier le plan avant de créer les ressources.
5. Tester la destruction et la recréation de l'environnement.

Commandes principales :

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Pour supprimer les ressources créées par Terraform :

```bash
terraform destroy
```

**Résultat attendu :** l'infrastructure peut être créée et supprimée à partir du code.

### Étape 4 — Configurer les machines avec Ansible

1. Créer l'inventaire des machines de test.
2. Écrire un playbook pour appliquer les configurations de sécurité de base.
3. Vérifier les utilisateurs, les permissions et les services inutiles.
4. Exécuter le playbook.
5. Vérifier les changements.

Commande principale :

```bash
ansible-playbook -i inventory.ini site.yml
```

**Résultat attendu :** la configuration des machines de test est automatisée et reproductible.

### Étape 5 — Ajouter les contrôles de sécurité

Nous allons utiliser quatre outils complémentaires.

| Outil | Test à réaliser |
|---|---|
| Gitleaks | Ajouter volontairement une fausse clé de test et vérifier qu'elle est détectée |
| Checkov | Introduire une mauvaise configuration Terraform et vérifier le rapport |
| Trivy | Analyser une image ou un fichier de configuration contenant une vulnérabilité ou une mauvaise pratique |
| Conftest | Écrire des règles personnalisées et vérifier qu'une configuration interdite est refusée |

**Résultat attendu :** les outils détectent les problèmes de sécurité avant la livraison.

### Étape 6 — Automatiser avec GitHub Actions

Créer le fichier :

```text
.github/workflows/security-pipeline.yml
```

Le workflow sera exécuté lors d'un `push` ou d'une `pull request`.

Ordre des contrôles :

1. Récupération du code.
2. Vérification du format et de la syntaxe Terraform.
3. Analyse des secrets avec Gitleaks.
4. Analyse IaC avec Checkov.
5. Vérification des politiques avec Conftest.
6. Analyse des fichiers et images avec Trivy.
7. Affichage des résultats dans GitHub Actions.

Le pipeline doit échouer lorsqu'une règle bloquante est violée. Il faut tester ce comportement avec des exemples volontairement non conformes.

**Résultat attendu :** chaque modification envoyée sur GitHub est contrôlée automatiquement.

### Étape 7 — Protéger les secrets

Pour cette première version :

- Les secrets nécessaires aux workflows seront stockés dans **GitHub Secrets**.
- Les variables locales seront placées dans un fichier `.env` non versionné.
- Les fichiers contenant des mots de passe ou des clés réelles ne seront jamais envoyés sur GitHub.
- Un fichier `.env.example` pourra présenter les noms des variables sans contenir de vraies valeurs.

Ajouter les fichiers sensibles dans `.gitignore` :

```gitignore
.env
*.tfvars
*.tfstate
*.tfstate.*
.terraform/
```

**Limite :** GitHub Secrets protège les valeurs utilisées par les workflows GitHub. Cela ne remplace pas un coffre-fort de secrets avec rotation et génération dynamique. Vault pourra être ajouté si cette exigence est obligatoire dans le cahier des charges.

### Étape 8 — Ajouter le monitoring

1. Lancer Prometheus et Grafana avec Docker Compose.
2. Configurer Prometheus pour collecter les métriques disponibles.
3. Connecter Grafana à Prometheus.
4. Créer un tableau de bord simple.
5. Ajouter des captures d'écran dans `docs/`.

**Résultat attendu :** un tableau de bord permet de visualiser les métriques des services surveillés.

### Étape 9 — Tester la détection de dérive

Une dérive (*configuration drift*) apparaît lorsqu'une ressource est modifiée manuellement sans modifier le code qui la décrit.

Pour la démonstration :

1. Déployer le laboratoire avec Terraform.
2. Modifier manuellement une ressource de test.
3. Relancer `terraform plan`.
4. Observer les différences entre l'état attendu et l'état actuel.
5. Enregistrer le résultat.

**Résultat attendu :** la différence entre le code et l'environnement est détectée.

Dans cette première version locale, le test est exécuté depuis la machine de travail. Il ne faut pas prétendre qu'un contrôle automatique fonctionne lorsque le PC est éteint.

---

## 7. Scénarios de sécurité à démontrer

Les scénarios ci-dessous sont des **tests à réaliser**. Le statut ne doit être déclaré « réussi » qu'après exécution et conservation d'une preuve.

| # | Scénario | Outil attendu | Preuve à conserver |
|---|---|---|---|
| 1 | Une fausse clé secrète est ajoutée au dépôt | Gitleaks | Rapport ou log GitHub Actions |
| 2 | Une règle autorise un accès réseau trop large | Checkov ou Conftest | Rapport de non-conformité |
| 3 | Une image Docker présente une vulnérabilité | Trivy | Rapport de scan |
| 4 | Une ressource est modifiée manuellement | Terraform | Résultat de `terraform plan` |
| 5 | Un conteneur possède une configuration dangereuse | Trivy ou Conftest | Rapport ou log du pipeline |

**Règle importante :** utiliser uniquement de fausses clés et des ressources de laboratoire. Ne jamais tester ces scénarios sur une infrastructure réelle sans autorisation.

---

## 8. Politiques de sécurité personnalisées

Le projet doit contenir au moins 10 règles personnalisées, si cette exigence est confirmée dans les consignes du PFA.

Exemples de règles à implémenter :

1. Refuser les ports d'administration accessibles à tout le monde.
2. Refuser les mots de passe écrits directement dans les fichiers de configuration.
3. Exiger le chiffrement lorsque le service le permet.
4. Refuser les conteneurs exécutés avec des privilèges excessifs.
5. Exiger des limites de ressources pour les conteneurs.
6. Refuser les images Docker utilisant le tag `latest` en environnement de livraison.
7. Exiger des noms et des tags pour identifier les ressources.
8. Refuser les services qui exposent inutilement leurs ports.
9. Exiger une configuration de journalisation pour les services concernés.
10. Refuser les configurations qui accordent des permissions excessives.

Chaque règle devra être accompagnée :
- d'une description ;
- d'un fichier de test conforme ;
- d'un fichier de test non conforme ;
- d'une preuve montrant le résultat du contrôle.

Les règles devront être adaptées aux formats réellement utilisés par le projet. Une règle ne doit pas être déclarée terminée avant d'avoir été testée.

---

## 9. Résultats et indicateurs de réussite

Les objectifs de validation sont :

- [ ] Les services du laboratoire peuvent être lancés et arrêtés.
- [ ] Terraform crée et supprime les ressources prévues.
- [ ] Ansible applique les configurations prévues.
- [ ] Gitleaks détecte une fausse clé secrète.
- [ ] Checkov détecte une mauvaise configuration IaC.
- [ ] Trivy produit un rapport d'analyse.
- [ ] Conftest bloque au moins une configuration interdite.
- [ ] GitHub Actions exécute automatiquement les contrôles.
- [ ] Une modification manuelle est détectée par Terraform.
- [ ] Prometheus et Grafana affichent les métriques disponibles.
- [ ] Les règles personnalisées sont documentées et testées.
- [ ] Les cinq scénarios disposent de preuves.

Ne coche une case qu'après avoir réalisé le test et conservé son résultat.

---

## 10. Captures d'écran et preuves

Les preuves seront ajoutées progressivement dans le rapport et dans le dépôt.

### 10.1 Architecture

Ajouter le schéma créé avec draw.io :

```text
docs/architecture/architecture.png
```

### 10.2 Pipeline GitHub Actions

Ajouter :
- une capture d'un pipeline réussi ;
- une capture d'un pipeline bloqué à cause d'une mauvaise configuration.

### 10.3 Rapports de sécurité

Ajouter des exemples de rapports :
- Gitleaks ;
- Checkov ;
- Trivy ;
- Conftest.

### 10.4 Monitoring

Ajouter une capture du tableau de bord Grafana.

### 10.5 Détection de dérive

Ajouter une capture du résultat de `terraform plan` après une modification manuelle.

Ne jamais ajouter de véritables mots de passe, clés API ou données personnelles dans les captures.

---

## 11. Suivi du projet et livrables

- **Suivi :** déposer les comptes rendus hebdomadaires dans `docs/suivi/`.
- **Documentation :** expliquer les installations, les configurations, les tests et les résultats.
- **Sécurité :** ne pas versionner de secrets.
- **Tests :** conserver les rapports et les captures d'écran.
- **Rapport final :** `PFA-5IIR-SecureIaC-Rapport.pdf`.
- **Date de remise indiquée :** dimanche 27 décembre 2026 à 18h00.

---

## 12. Ressources officielles pour apprendre les outils

Voici les documentations à utiliser pendant la réalisation :

| Outil | Documentation |
|---|---|
| GitHub Actions | https://docs.github.com/actions |
| WSL | https://learn.microsoft.com/windows/wsl/ |
| Docker | https://docs.docker.com/ |
| Terraform | https://developer.hashicorp.com/terraform/docs |
| Ansible | https://docs.ansible.com/ |
| Gitleaks | https://github.com/gitleaks/gitleaks |
| Checkov | https://www.checkov.io/ |
| Trivy | https://trivy.dev/ |
| Conftest | https://www.conftest.dev/ |
| Prometheus | https://prometheus.io/docs/ |
| Grafana | https://grafana.com/docs/ |
| draw.io | https://www.drawio.com/ |

---

## 13. Périmètre et limites de cette première version

Pour que le projet reste réalisable et compréhensible, la première version se concentre sur :

- un laboratoire local gratuit ;
- une infrastructure décrite avec Terraform ;
- des services conteneurisés avec Docker ;
- des configurations automatisées avec Ansible ;
- des contrôles de sécurité automatisés dans GitHub Actions ;
- des règles personnalisées avec Conftest ;
- une détection de dérive par comparaison Terraform ;
- un monitoring avec Prometheus et Grafana.

Les éléments suivants sont des extensions, à ajouter uniquement si le temps et les exigences du PFA le permettent :

- véritable Cloud public AWS ou Azure ;
- tunnel VPN site-à-site WireGuard ou IPsec ;
- cluster Kubernetes et contrôleur d'admission Kyverno ;
- HashiCorp Vault avec secrets dynamiques ;
- surveillance et détection de dérive sur une infrastructure distante.

**Avant de commencer le développement, faire valider ce périmètre simplifié par l'encadrant.** Le README initial mentionne une infrastructure hybride, un VPN, Kubernetes, Vault et plusieurs autres composants. Si ces éléments sont des exigences obligatoires du cahier des charges, il faudra les conserver dans le périmètre final, même si leur réalisation est progressive.
