# SecureIaC — Chaîne DevSecOps Policy-as-Code

> **Projet de fin d'année (PFA) — 5IIR, Cybersécurité & Réseaux**  
> **Établissement :** École Marocaine des Sciences de l'Ingénieur (EMSI)  
> **Année universitaire :** 2026–2027  
> **Binôme :** Othmane CHOUGRAD & Ait Lhou Hibat Allah  
> **Encadrement :** Pr. Hafssa NACIRI

---

## 1. Présentation

Ce projet consiste à concevoir et mettre en œuvre une chaîne **DevSecOps Policy-as-Code** qui vérifie automatiquement la sécurité des configurations d'infrastructure et des images de conteneurs avant leur validation.

Le dépôt contient le code d'infrastructure, les playbooks de configuration, les politiques de sécurité, les fichiers de conteneurs, les workflows GitHub Actions, les tests et la documentation.

Le cycle général est le suivant :

1. Le développeur modifie le code dans le dépôt Git.
2. Un `push` ou une `pull request` déclenche GitHub Actions.
3. Les outils de sécurité analysent les secrets, le code Terraform, les configurations et les images Docker.
4. OPA/Conftest vérifie les règles personnalisées définies dans le dépôt.
5. Une violation bloquante fait échouer le workflow. Le développeur corrige la configuration puis relance les contrôles.
6. L'infrastructure locale est créée avec Terraform, puis les services sont déployés/configurés avec Ansible et Docker.
7. Prometheus et Grafana servent à superviser les services du laboratoire.

**Périmètre important :** le laboratoire est exécuté localement sur Windows 11 avec WSL2/Ubuntu et Docker Desktop. Les zones « Cloud » et « On-Premise » sont des environnements Docker isolés qui illustrent une architecture hybride. Ce projet ne déploie pas actuellement un véritable cloud public et ne met pas en place un VPN site-à-site réel.

## 2. Outils et technologies

| Besoin | Outil | Rôle dans le projet |
|---|---|---|
| Gestion du code | Git + GitHub | Versionner le code, collaborer et conserver l'historique |
| CI/CD | GitHub Actions | Déclencher automatiquement les contrôles à chaque push/PR |
| Environnement Linux | WSL2 + Ubuntu | Fournir le terminal de travail Linux sous Windows |
| Conteneurs | Docker Desktop + Docker Compose | Exécuter les services et les composants du laboratoire |
| Infrastructure as Code | Terraform | Créer les réseaux Docker représentant les zones du laboratoire |
| Configuration/déploiement | Ansible + `community.docker` | Déployer et configurer les conteneurs Nginx |
| Détection de secrets | Gitleaks | Repérer les secrets accidentellement commités |
| Analyse IaC | Checkov | Analyser les fichiers Terraform et relever les mauvaises pratiques |
| Scan de vulnérabilités | Trivy | Scanner les images Docker et les configurations |
| Policy-as-Code | Open Policy Agent (OPA) + Conftest | Évaluer les configurations à partir de règles Rego personnalisées |
| Secrets CI | GitHub Secrets | Fournir des secrets aux workflows sans les écrire dans le dépôt |
| Supervision | Prometheus + Blackbox Exporter + Grafana | Sonder les services HTTP, stocker les métriques et les visualiser |
| Architecture | diagrams.net / draw.io | Créer le schéma d'architecture |

### Pourquoi cette combinaison ?

- GitHub Actions est directement intégré au dépôt GitHub.
- Terraform décrit les ressources de manière déclarative et reproductible.
- Ansible automatise le déploiement des conteneurs sans devoir effectuer les opérations manuellement.
- Gitleaks, Checkov, Trivy et Conftest couvrent des catégories de contrôles complémentaires.
- Prometheus collecte les résultats de sondes et Grafana les présente sous forme de tableaux de bord.
- Docker permet de réaliser un laboratoire sans louer de machines cloud.

## 3. Architecture fonctionnelle

```text
                  Développeur / Binôme
                           |
                     Git commit / push
                           |
                           v
                 +---------------------+
                 |       GitHub        |
                 | Dépôt du projet     |
                 +---------------------+
                           |
                    Push / Pull Request
                           |
                           v
                 +---------------------+
                 |   GitHub Actions    |
                 | Pipeline DevSecOps  |
                 +---------------------+
                           |
        +------------------+--------------------+
        |                  |                    |
        v                  v                    v
    Gitleaks            Checkov               Trivy
  Secrets Git       Terraform / IaC     Images et configurations
        |                  |                    |
        +------------------+--------------------+
                           |
                           v
                    OPA / Conftest
                 Politiques Rego du projet
                           |
                    Conforme / Non conforme
                           |
               +-----------+-----------+
               |                       |
             Échec                   Succès
         Correction du code       Validation CI
                                       |
                                       v
                         Laboratoire local Docker
                                       |
                         Terraform : réseaux Docker
                                       |
                         Ansible : déploiement Nginx
                                       |
                 +---------------------+--------------------+
                 |                                          |
                 v                                          v
        Zone simulée Cloud                       Zone simulée On-Premise
        secureiac_cloud                          secureiac_onprem
        Nginx : 127.0.0.1:8080                   Nginx : accès interne
                 |                                          |
                 +---------------------+--------------------+
                                       |
                              Supervision HTTP
                                       |
                        Blackbox Exporter + Prometheus
                                       |
                                    Grafana
```

Un troisième réseau Docker `secureiac_monitoring` est réservé aux composants de supervision. Le réseau On-Premise est configuré comme réseau Docker `internal`, sans publication de port sur l'hôte. La séparation des réseaux Docker ne doit pas être décrite comme un VPN ou comme une interconnexion réelle entre un cloud public et un datacenter.

## 4. Environnement de développement

### Configuration cible

- Windows 11 Pro
- WSL2 avec Ubuntu
- Docker Desktop avec intégration WSL2 activée
- Git et compte GitHub
- 32 Go de RAM sur la machine de développement

### Dépôt local

Le dépôt utilisé dans l'environnement de travail est :

```text
~/projects/PFA-5IIR-DevSecOps-Othmane_Hiba
```

Commandes de vérification :

```bash
git --version
docker --version
docker compose version
terraform --version
ansible --version
gitleaks version
trivy --version
conftest --version
opa version
```

Checkov peut être installé dans un environnement virtuel dédié. Si nécessaire, l'activer avant son utilisation :

```bash
source ~/venvs/checkov/bin/activate
checkov --version
```

Pour Ansible, le module Docker et sa collection sont nécessaires :

```bash
pipx inject ansible docker
ansible-galaxy collection install community.docker
```

## 5. Organisation du dépôt

La structure de référence du projet est la suivante. Certains fichiers de rapports ou de documentation sont créés au fur et à mesure des tests :

```text
PFA-5IIR-DevSecOps-Othmane_Hiba/
├── README.md
├── .gitignore
├── .github/
│   └── workflows/
│       └── security-pipeline.yml
├── docs/
│   ├── architecture/
│   │   ├── architecture.drawio
│   │   └── architecture.png
│   ├── suivi/
│   └── rapport/
├── infra/
│   ├── terraform/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── ansible/
│   │   ├── inventory.ini
│   │   └── site.yml
│   ├── docker/
│   │   ├── docker-compose.yml
│   │   └── nginx/
│   │       └── Dockerfile
│   └── ...
├── policies/
│   └── security.rego
├── monitoring/
│   ├── docker-compose.yml
│   ├── prometheus.yml
│   ├── blackbox.yml
│   └── .env.example
└── tests/
    ├── scenarios/
    └── resultats/
```

Adapter cette arborescence aux fichiers réellement présents dans le dépôt. Ne pas créer ou documenter un fichier comme existant avant de l'avoir ajouté.

## 6. Infrastructure locale avec Terraform

Terraform utilise le fournisseur Docker (`kreuzwerker/docker`) pour gérer trois réseaux :

| Réseau | Fonction | Particularité |
|---|---|---|
| `secureiac_cloud` | Zone applicative simulant le Cloud | Réseau Docker bridge |
| `secureiac_onprem` | Zone interne simulant l'On-Premise | Réseau Docker bridge `internal` |
| `secureiac_monitoring` | Réseau des outils de supervision | Réseau Docker bridge |

Fichiers Terraform :

- `infra/terraform/main.tf` : fournisseur Docker et ressources réseau.
- `infra/terraform/variables.tf` : variables du projet, notamment le préfixe de nommage.
- `infra/terraform/outputs.tf` : noms des réseaux créés.

Commandes à exécuter depuis WSL2 :

```bash
cd ~/projects/PFA-5IIR-DevSecOps-Othmane_Hiba/infra/terraform
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

Pour afficher les ressources :

```bash
docker network ls
terraform output
```

Pour supprimer les ressources gérées par Terraform, après avoir vérifié les conséquences :

```bash
terraform destroy
```

Le test de dérive consiste à modifier ou supprimer manuellement une ressource de laboratoire, puis à exécuter `terraform plan` afin d'observer l'écart entre l'état déclaré et l'état réel.

## 7. Déploiement avec Ansible et Docker

Ansible utilise la collection `community.docker` pour déployer deux conteneurs Nginx :

| Conteneur | Réseau | Accès prévu |
|---|---|---|
| `secureiac-cloud-web` | `secureiac_cloud` | Port publié localement sur `127.0.0.1:8080` |
| `secureiac-onprem-web` | `secureiac_onprem` | Pas de port publié sur l'hôte ; accès depuis le réseau Docker interne |

Le playbook `infra/ansible/site.yml` configure notamment :

- une politique de redémarrage `unless-stopped` ;
- des limites mémoire et CPU ;
- un système de fichiers racine en lecture seule (`read_only`) ;
- des répertoires temporaires en `tmpfs` ;
- `no-new-privileges:true` ;
- la suppression des capacités Linux par défaut (`cap_drop: ALL`) et l'ajout des seules capacités requises par le démarrage de Nginx (`CHOWN`, `SETGID`, `SETUID`, `NET_BIND_SERVICE`).

Ces capacités doivent être réévaluées si l'image, l'utilisateur ou la configuration Nginx change. Elles ne constituent pas une garantie absolue de sécurité.

Vérifier puis exécuter le playbook depuis la racine du dépôt :

```bash
ansible-playbook --syntax-check -i infra/ansible/inventory.ini infra/ansible/site.yml
ansible-playbook -i infra/ansible/inventory.ini infra/ansible/site.yml
```

Contrôler l'état des conteneurs :

```bash
docker ps
```

Tester le service Cloud :

```bash
curl -I --max-time 5 http://127.0.0.1:8080
```

Tester le service On-Premise depuis son réseau Docker :

```bash
docker run --rm --network secureiac_onprem curlimages/curl:8.12.1 -I --max-time 5 http://secureiac-onprem-web:80
```

Le résultat attendu pour les deux requêtes est une réponse HTTP `200 OK`. Si un test échoue, examiner d'abord les journaux :

```bash
docker logs --tail 50 secureiac-cloud-web
docker logs --tail 50 secureiac-onprem-web
```

## 8. Image Nginx et analyse Trivy

Pour éviter de dépendre directement d'une image non mise à jour, le projet prévoit une image Nginx construite localement à partir d'une image de base versionnée, avec mise à niveau des paquets Alpine pendant le build.

Dockerfile prévu : `infra/docker/nginx/Dockerfile`.

Exemple de construction :

```bash
docker build --no-cache \
  -t secureiac-nginx:1.30.8-hardened \
  -f infra/docker/nginx/Dockerfile \
  infra/docker/nginx
```

Scan local :

```bash
trivy image --severity HIGH,CRITICAL secureiac-nginx:1.30.8-hardened
```

Le paramètre `--ignore-unfixed` peut être utilisé si la politique du projet accepte explicitement de ne pas bloquer sur les vulnérabilités sans correctif disponible :

```bash
trivy image --ignore-unfixed --severity HIGH,CRITICAL secureiac-nginx:1.30.8-hardened
```

Cette option ne corrige pas les vulnérabilités : elle filtre les résultats pour lesquels aucun correctif n'est disponible. Les résultats doivent rester consultables et être documentés. La version du tag de base doit être vérifiée avant chaque mise à jour du projet ; un tag versionné n'est pas une preuve qu'une image est exempte de vulnérabilités.

**Cohérence des images :** si Ansible déploie `secureiac-nginx:1.30.8-hardened`, le build de cette image doit avoir été exécuté sur la machine Docker utilisée par Ansible. Le workflow GitHub Actions doit lui aussi construire l'image avant de la scanner, car le runner GitHub ne partage pas automatiquement les images Docker locales du poste de développement.

## 9. Politiques de sécurité avec OPA / Conftest

Les règles personnalisées sont écrites en Rego dans `policies/security.rego` et exécutées avec Conftest.

Les contrôles prévus/couverts par les règles comprennent notamment :

1. Refuser les conteneurs privilégiés (`privileged`).
2. Refuser le mode réseau `host`.
3. Refuser l'ajout de toutes les capacités Linux (`cap_add: ALL`).
4. Refuser le partage du namespace PID de l'hôte.
5. Refuser les images utilisant le tag `latest`.
6. Refuser l'exposition de ports sensibles (SSH, Docker API, bases de données, etc.).
7. Refuser les secrets écrits en clair dans les variables d'environnement.
8. Exiger une limite mémoire.
9. Exiger une limite CPU.
10. Exiger une politique de redémarrage explicite.
11. Exiger `no-new-privileges:true`.
12. Exiger un système de fichiers racine en lecture seule.

Exécuter les politiques sur les fichiers de configuration du dépôt :

```bash
conftest test infra/docker/docker-compose.yml monitoring/docker-compose.yml -p policies
```

Exécuter un scénario volontairement non conforme :

```bash
conftest test tests/scenarios/insecure-compose.yml -p policies
```

Un scénario négatif doit être refusé par Conftest. Un scénario positif doit passer. Les règles doivent être adaptées au format réellement analysé et testées avec des exemples conformes et non conformes.

## 10. Contrôles de sécurité locaux

### Gitleaks — secrets

Scan du dépôt :

```bash
gitleaks detect --source . --redact
```

Pour une démonstration, utiliser uniquement une fausse clé de test dans un fichier temporaire, puis supprimer ce fichier. Ne jamais utiliser une vraie clé AWS, un vrai token ou un vrai mot de passe.

### Checkov — Terraform

Activer l'environnement virtuel si Checkov y est installé :

```bash
source ~/venvs/checkov/bin/activate
checkov -d infra/terraform --framework terraform
```

### Trivy — images et configurations

```bash
trivy image --severity HIGH,CRITICAL secureiac-nginx:1.30.8-hardened
trivy config .
```

### Conftest — politiques

```bash
conftest test infra/docker/docker-compose.yml monitoring/docker-compose.yml -p policies
```

Les scans peuvent produire des faux positifs ou des alertes non corrigibles. Il faut examiner les détails, la version du paquet concerné, le correctif disponible et le contexte d'exposition, plutôt que supprimer systématiquement les alertes.

## 11. Pipeline GitHub Actions

Le workflow principal se trouve dans :

```text
.github/workflows/security-pipeline.yml
```

Il est prévu pour se déclencher sur les `push` et les `pull_request` ciblant `main`, ainsi que manuellement avec `workflow_dispatch`.

Les étapes du workflow sont :

1. Checkout du dépôt.
2. Vérification du format Terraform (`terraform fmt -check -recursive`).
3. Initialisation Terraform sans backend (`terraform init -backend=false`).
4. Validation Terraform (`terraform validate`).
5. Détection de secrets avec Gitleaks.
6. Analyse Terraform avec Checkov.
7. Installation et exécution de Conftest sur les configurations.
8. Construction de l'image Nginx durcie.
9. Scan Trivy de cette image avec les sévérités `HIGH,CRITICAL`.

Exemple de configuration de l'étape Trivy utilisée dans le workflow :

```yaml
- name: Trivy image vulnerability scan
  uses: aquasecurity/trivy-action@v0.36.0
  with:
    scan-type: image
    image-ref: secureiac-nginx:1.30.8-hardened
    severity: HIGH,CRITICAL
    ignore-unfixed: true
    exit-code: "1"
    format: table
```

Le tag d'action doit être vérifié dans le dépôt officiel avant mise à jour. Une action introuvable provoque une erreur de résolution avant même l'exécution du scan. Le code de sortie `1` signifie qu'une vulnérabilité correspondant aux critères bloquants a été trouvée ; le pipeline doit alors échouer afin d'empêcher une validation silencieuse.

**Attention :** `ignore-unfixed: true` filtre les vulnérabilités sans correctif connu ; il ne faut pas le présenter comme une correction. Les rapports de scan et les décisions d'acceptation doivent être conservés.

Après une modification :

```bash
git add .
git commit -m "Update DevSecOps security pipeline"
git push origin main
```

Consulter ensuite l'onglet **Actions** du dépôt GitHub pour identifier l'étape réussie ou échouée et lire le journal correspondant.

## 12. Secrets et fichiers sensibles

- Les secrets nécessaires aux workflows sont stockés dans **GitHub Secrets**.
- Les variables locales, comme les identifiants Grafana, sont conservées dans un fichier `.env` non versionné.
- Un fichier `.env.example` ne contient que des noms de variables et des valeurs fictives.
- Aucun mot de passe, token, clé API ou fichier d'état Terraform sensible ne doit être envoyé sur GitHub.

Exemple de règles `.gitignore` :

```gitignore
.env
.env.*
!.env.example
.terraform/
*.tfstate
*.tfstate.*
*.tfvars
!*.tfvars.example
__pycache__/
*.pyc
.venv/
venv/
*.log
.DS_Store
Thumbs.db
```

Le fichier `.terraform.lock.hcl` doit normalement être versionné afin de stabiliser les versions des fournisseurs Terraform.

GitHub Secrets protège les valeurs utilisées par les workflows GitHub ; ce mécanisme ne remplace pas un coffre-fort de secrets avec rotation et secrets dynamiques.

## 13. Supervision avec Prometheus, Blackbox Exporter et Grafana

La supervision locale utilise :

- **Prometheus** : collecte et conserve les métriques.
- **Blackbox Exporter** : effectue des sondes HTTP vers le service Cloud.
- **Grafana** : affiche les métriques sous forme de tableaux de bord.

Fichiers de configuration :

```text
monitoring/
├── docker-compose.yml
├── prometheus.yml
├── blackbox.yml
├── .env
└── .env.example
```

Le fichier `.env` doit rester local et ne doit pas être commité. Exemple de lancement :

```bash
docker compose --env-file monitoring/.env -f monitoring/docker-compose.yml up -d
docker compose --env-file monitoring/.env -f monitoring/docker-compose.yml ps
```

Interfaces locales prévues :

- Prometheus : `http://localhost:9090`
- Grafana : `http://localhost:3000`

Dans Grafana, ajouter Prometheus comme source de données avec l'URL interne Docker :

```text
http://prometheus:9090
```

Exemples de métriques à visualiser :

- `probe_success` : indique si la sonde HTTP a réussi ;
- `probe_duration_seconds` : durée de la sonde ;
- `probe_http_status_code` : code HTTP retourné.

Les interfaces ne sont disponibles que lorsque les conteneurs de supervision sont effectivement démarrés. Les captures d'écran du tableau de bord doivent être ajoutées après validation réelle.

## 14. Scénarios de test et preuves

Les scénarios suivants doivent être exécutés dans le laboratoire et documentés. Ne déclarer un test réussi qu'après avoir conservé sa preuve.

| # | Scénario | Outil(s) | Preuve attendue |
|---|---|---|---|
| 1 | Détecter une fausse clé secrète | Gitleaks | Log ou rapport Gitleaks |
| 2 | Détecter une configuration Terraform risquée | Checkov | Rapport Checkov |
| 3 | Refuser une configuration de conteneur non conforme | OPA / Conftest | Sortie Conftest avec règle violée |
| 4 | Détecter des vulnérabilités dans l'image Nginx | Trivy | Rapport avant/après mise à jour |
| 5 | Détecter une dérive après modification manuelle d'une ressource | Terraform | Sortie `terraform plan` |
| 6 | Vérifier la séparation des zones Docker | Docker | Inspection des réseaux et tests de connectivité |
| 7 | Vérifier la disponibilité HTTP du service Cloud | curl / Blackbox Exporter | Réponse HTTP et métriques Prometheus |
| 8 | Vérifier le comportement des conteneurs durcis | Docker inspect / logs | Capacités, `read_only`, options de sécurité et journaux |

Commandes utiles :

```bash
docker network inspect secureiac_cloud
docker network inspect secureiac_onprem
docker network inspect secureiac_monitoring
docker inspect secureiac-cloud-web
docker inspect secureiac-onprem-web
```

Pour vérifier les paramètres de sécurité du conteneur Cloud :

```bash
docker inspect secureiac-cloud-web --format 'ReadOnly={{.HostConfig.ReadonlyRootfs}} CapDrop={{json .HostConfig.CapDrop}} CapAdd={{json .HostConfig.CapAdd}}'
```

## 15. Rapports et livrables

Les résultats peuvent être conservés dans :

```text
tests/resultats/
```

Exemples de rapports à produire :

- `gitleaks-report.json`
- `checkov-report.json`
- `trivy-report.json`
- `conftest-report.json`

Documentation et preuves :

- schéma d'architecture dans `docs/architecture/` ;
- comptes rendus dans `docs/suivi/` ;
- captures du pipeline GitHub Actions ;
- rapports des scans de sécurité ;
- captures Grafana ;
- résultats des tests de dérive et de segmentation réseau ;
- rapport final du PFA.

Ne jamais intégrer de secrets réels ou de données personnelles dans les rapports et captures.

## 16. Critères de validation

- [ ] Terraform initialise, valide et crée les trois réseaux Docker.
- [ ] Ansible déploie les deux conteneurs Nginx.
- [ ] Le service Cloud répond sur `127.0.0.1:8080`.
- [ ] Le service On-Premise répond depuis son réseau Docker interne.
- [ ] Les paramètres de durcissement des conteneurs sont vérifiés.
- [ ] Gitleaks détecte une fausse clé de test.
- [ ] Checkov analyse les fichiers Terraform.
- [ ] Conftest accepte un scénario conforme et rejette un scénario non conforme.
- [ ] Trivy analyse l'image Nginx réellement construite et utilisée.
- [ ] GitHub Actions exécute les contrôles sur push et pull request.
- [ ] Une dérive est détectée par `terraform plan`.
- [ ] Prometheus collecte les métriques de sonde.
- [ ] Grafana affiche un tableau de bord exploitable.
- [ ] Les scénarios et les résultats sont accompagnés de preuves.

## 17. Limites et évolutions possibles

La version actuelle est un laboratoire local pédagogique. Elle ne doit pas être présentée comme une infrastructure de production ni comme une architecture cloud hybride réellement interconnectée.

Extensions possibles selon les exigences de l'encadrant et le temps disponible :

- déploiement sur un véritable compte AWS ou Azure ;
- connexion sécurisée entre sites avec WireGuard ou IPsec ;
- gestion centralisée des secrets avec Vault ;
- orchestration Kubernetes et politiques d'admission ;
- collecte de journaux centralisée et alerting avancé ;
- détection périodique de dérive sur une infrastructure distante.

Ces extensions ne sont pas considérées comme réalisées tant qu'elles n'ont pas été déployées et testées.

## 18. Documentation officielle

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
| OPA | https://www.openpolicyagent.org/docs/latest/ |
| Prometheus | https://prometheus.io/docs/ |
| Blackbox Exporter | https://github.com/prometheus/blackbox_exporter |
| Grafana | https://grafana.com/docs/ |
| diagrams.net | https://www.drawio.com/ |

---

**Principe de rédaction du rapport :** distinguer systématiquement ce qui est conçu, ce qui est configuré, ce qui a été exécuté et ce qui a été validé par une preuve. Un contrôle qui échoue est un résultat de sécurité à analyser et corriger, pas un test à masquer.
