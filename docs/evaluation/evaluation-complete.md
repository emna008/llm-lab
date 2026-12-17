# Évaluation — Reconstruire l'assistant, puis déployer ses modèles par le pipeline

## Présentation

**Durée** : 9 à 10 heures, en quatre séances · **Noté sur 20**, plus 3 points de bonus, note plafonnée à 20

### Ce que vous allez faire

Vous allez reconstruire, de zéro, un assistant de discussion déployé sur AWS, puis automatiser le déploiement de ses modèles. Le travail se fait en trois temps :

1. **La partie obligatoire** (étapes 1 à 5) : effacer vos anciennes tentatives, puis refaire les labs 4 à 7 de la formation : la pile CloudFormation, le pipeline CI/CD, le modèle affiné et la recherche documentaire (RAG).
2. **L'évaluation** (parties 1 à 9) : créer un registre de modèles dans S3, faire déployer le modèle par le pipeline, publier une deuxième version, revenir en arrière, et personnaliser l'interface.
3. **Les bonus** : basculer en direct entre deux modèles (bonus A), et prouver que vous avez réussi votre propre fine-tuning dans Colab (bonus B).

À la fin, votre dépôt GitHub doit avoir la même structure que le dépôt de référence de l'enseignant : la page « État final, aide et nettoyage » la décrit fichier par fichier.

```
Colab (entraînement) ──URL d'envoi──▶ S3 : llm-lab-modeles-COMPTE/NOM/VERSION/model.gguf
                                         │
deploy/modele.env (dans le dépôt) ──git push──▶ pipeline, job deploy, sur l'instance :
                                         téléchargement ▶ vérification SHA-256 ▶ ollama create ▶ .env ▶ redémarrage ▶ contrôle
```

### Conventions

Chaque étape donne l'action exacte, puis *le résultat attendu en italique*. Remplacez :

- `COMPTE` par votre numéro de compte AWS à 12 chiffres ;
- `GITHUB` par votre nom de compte GitHub ;
- `MON-CODE` par le code d'accès que vous choisissez pour l'interface (6 caractères au moins, sans espace) ;
- `PRÉNOM` par votre prénom.

> **Connexion lente ?** Ce travail reste faisable : aucun gros fichier ne passe par votre connexion. Les modèles circulent entre Google, Hugging Face et AWS. Gardez l'onglet Colab ouvert pendant l'entraînement : en cas de coupure, le calcul continue et vous retrouvez vos variables en rouvrant l'onglet. Si un terminal CloudShell ou Session Manager se ferme, rouvrez-le et relancez la dernière commande.

### Organisation conseillée

Une session Learner Lab dure 4 heures. Tout est conservé d'une séance à l'autre (dépôt, registre S3, modèles sur l'instance) : en reprenant, faites **Start Lab**, redémarrez l'instance `llm-lab` dans la console EC2, et relevez sa nouvelle adresse.

| Séance | Contenu | Durée |
| --- | --- | --- |
| 1 | Étape 1 (repartir de zéro), étape 2 (Lab 4), étape 3 (Lab 5) | 2 h 45 |
| 2 | Étape 4 (Lab 6), étape 5 (Lab 7) | 2 h |
| 3 | Parties 1 à 7 | 3 h |
| 4 | Parties 8 et 9, bonus A et B | 2 h |

### Rendu

Créez à la racine de votre dépôt un fichier `RENDU.md`. Au fil du travail, ajoutez-y les captures et réponses demandées, signalées par **📸 Rendu**. Pour ajouter une capture dans l'éditeur web de GitHub, faites-la glisser dans le texte. À la fin, envoyez à l'enseignant l'adresse de votre dépôt.

### Barème

| Travail | Ce qui est évalué | Points |
| --- | --- | --- |
| Étapes 2 à 5 | Les preuves demandées pour les labs 4 à 7 | 4 |
| Parties 1 et 2 | Registre S3 versionné, modèle v1 publié | 2 |
| Parties 3 à 5 | Fichiers `deploy/`, pipeline modifié, v1 déployée par le pipeline | 4 |
| Parties 6 et 7 | Version v2 publiée, déployée par un commit, retour à v1 puis à v2 | 3 |
| Partie 8 | Interface personnalisée, test mis à jour | 3 |
| Partie 9 | Questions de synthèse | 4 |
| Bonus A (partie 10) | Bascule directe entre v1 et v2 | +1 |
| Bonus B | Fine-tuning réussi dans Colab, avec les preuves demandées | +2 |

## Étape 1 — Repartir de zéro

**Durée** : 20 min · **Objectif** : effacer tout ce qui reste de vos essais précédents, pour que chaque commande de la suite donne exactement le résultat annoncé.

Si vous n'avez jamais rien fait dans votre Learner Lab, faites quand même cette étape : les commandes ne signalent aucune erreur quand il n'y a rien à effacer.

> **Vous faites l'évaluation sur un nouveau compte Learner Lab ?** C'est prévu : faites toute l'étape 1. Côté AWS, les commandes ne trouveront rien à effacer. Côté GitHub, repartez bien d'un dépôt neuf (1.3) : un ancien dépôt contient des chemins S3 avec le numéro de votre ancien compte, et son exécuteur pointe vers une instance qui n'existe pas dans le nouveau. Si vous changez de compte en cours d'évaluation, voyez la page « État final, aide et nettoyage ».

### 1.1 — Ouvrir la console AWS

1. Connectez-vous à AWS Academy et ouvrez le cours **AWS Academy Learner Lab**.
2. Cliquez **Modules**, puis **Launch AWS Academy Learner Lab**.
3. Cliquez **Start Lab**, en haut à droite. *Attendu : le point à côté de « AWS » passe du rouge au vert en 1 à 3 minutes.*
4. Cliquez sur **AWS**, à côté du point vert. *Attendu : la console AWS s'ouvre dans un nouvel onglet.*
5. En haut à droite de la console, vérifiez que la région est **United States (N. Virginia)**, c'est-à-dire `us-east-1`.
6. Cliquez l'icône **CloudShell** (un terminal, dans la barre du haut). *Attendu : un terminal s'ouvre en bas de page en moins d'une minute.*

### 1.2 — Effacer vos anciennes ressources AWS

Dans CloudShell, collez ce bloc en entier, puis appuyez sur **Entrée**. Il supprime, s'ils existent : la pile `llm-lab` et son instance, les instances `llm-manuel` des labs 1 à 3, le dépôt d'images `llm-app`, votre registre de modèles, les groupes de sécurité créés à la main, et votre ancienne copie du dépôt dans CloudShell.

```bash
echo "== 1/6 Pile llm-lab et son instance"
aws cloudformation delete-stack --stack-name llm-lab
aws cloudformation wait stack-delete-complete --stack-name llm-lab
echo "== 2/6 Instances créées à la main"
IDS=$(aws ec2 describe-instances --filters "Name=tag:Name,Values=llm-manuel*" "Name=instance-state-name,Values=pending,running,stopping,stopped" --query "Reservations[].Instances[].InstanceId" --output text)
if [ -n "$IDS" ]; then aws ec2 terminate-instances --instance-ids $IDS > /dev/null; aws ec2 wait instance-terminated --instance-ids $IDS; echo "supprimées : $IDS"; else echo "aucune"; fi
echo "== 3/6 Dépôt d'images llm-app"
aws ecr delete-repository --repository-name llm-app --force > /dev/null 2>&1 && echo "supprimé" || echo "aucun"
echo "== 4/6 Registre de modèles"
python3 - llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text) <<'FIN'
import sys, boto3
from botocore.exceptions import ClientError
try:
    registre = boto3.resource("s3").Bucket(sys.argv[1])
    registre.object_versions.delete()
    registre.delete()
    print("supprimé")
except ClientError:
    print("aucun")
FIN
echo "== 5/6 Groupes de sécurité créés à la main"
for G in $(aws ec2 describe-security-groups --filters "Name=group-name,Values=launch-wizard-*" --query "SecurityGroups[].GroupId" --output text); do aws ec2 delete-security-group --group-id $G && echo "supprimé : $G"; done
echo "== 6/6 Ancienne copie du dépôt dans CloudShell"
rm -rf ~/llm-lab && echo "fait"
```

*Attendu, après une à trois minutes : six titres `== …`, chacun suivi de `supprimé`, `aucun`, `aucune` ou `fait`.*

**Ne supprimez rien d'autre à la main.** En particulier, la pile dont le nom commence par `c` suivi de chiffres et de lettres appartient au Learner Lab lui-même.

### 1.3 — Repartir d'un dépôt GitHub neuf

1. Si vous avez déjà un dépôt `llm-lab` sur votre compte GitHub, renommez-le pour garder votre travail des labs : dépôt > **Settings** > **Repository name**, saisissez `llm-lab-ancien`, puis **Rename**. Son exécuteur et ses chemins S3 désignent votre ancien compte AWS : ce dépôt ne servira plus que de souvenir. Vous pouvez aussi le supprimer (**Settings** > tout en bas, **Delete this repository**).
2. Ouvrez le dépôt du cours, indiqué par l'enseignant, puis cliquez **Use this template** > **Create a new repository**.
3. Dans **Repository name**, saisissez `llm-lab`. Choisissez **Public**. Cliquez **Create repository**. *Attendu : votre dépôt `GITHUB/llm-lab` contient notamment les dossiers `app`, `finetune`, `infra`, `pipeline` et `tests`, et le fichier `app/connaissances.md`.*

Le dépôt doit être **public** : l'instance le clonera sans mot de passe à l'étape 2.

### 1.4 — Vérifier que tout est propre

Dans CloudShell :

```bash
aws sts get-caller-identity --query Account --output text
aws cloudformation describe-stacks --stack-name llm-lab --query "Stacks[0].StackStatus" --output text
aws ecr describe-repositories --query "repositories[].repositoryName" --output text
```

*Attendu : votre numéro de compte à 12 chiffres, notez-le ; puis `An error occurred (ValidationError) … Stack with id llm-lab does not exist` ; puis une ligne vide.*

**📸 Rendu** : la sortie de ces trois commandes.

## Étape 2 — Lab 4 : tout recréer avec CloudFormation

**Durée** : 60 min · **Prérequis** : étape 1 · **Objectif** : remplacer les manipulations des labs 1 et 2 par un fichier, `infra/stack.yaml`, qui reconstruit le service sans intervention.

### Tâche 0 — Créer le dépôt d'images ECR

Le pipeline de l'étape 3 range dans ce dépôt d'images chaque version de l'application. Dans CloudShell :

```bash
aws ecr create-repository --repository-name llm-app --region us-east-1
```

*Attendu : un JSON contenant `"repositoryUri": "COMPTE.dkr.ecr.us-east-1.amazonaws.com/llm-app"`.*

### Tâche 1 — Déployer la pile

1. Ouvrez **CloudShell** et clonez votre dépôt. Remplacez `GITHUB`.

```bash
git clone https://github.com/GITHUB/llm-lab.git && cd llm-lab
```

2. Déployez la pile. Remplacez `GITHUB` et `MON-CODE`.

```bash
aws cloudformation deploy --stack-name llm-lab \
  --template-file infra/stack.yaml \
  --parameter-overrides AccessCode=MON-CODE \
      RepoUrl=https://github.com/GITHUB/llm-lab.git
```

*Attendu après 40 secondes environ : `Successfully created/updated stack - llm-lab`.*

3. Affichez l'adresse du service.

```bash
aws cloudformation describe-stacks --stack-name llm-lab \
  --query "Stacks[0].Outputs" --output table
```

*Attendu : deux lignes, `InstanceId` et `Url`.*

### Tâche 2 — Suivre l'installation automatique

La pile est « créée » dès que l'instance démarre, mais le script de démarrage travaille encore : Docker, clonage du dépôt, construction de l'image, téléchargement d'Ollama et du modèle. Pendant le test, le service était prêt **4 minutes 30** après la création de la pile.

1. Console EC2 > instance `llm-lab` > **Connect** > **Session Manager** > **Connect**.
2. Suivez le journal.

```bash
sudo tail -f /var/log/llm-lab-setup.log
```

*Attendu : le journal défile, puis se termine par les lignes `verifying sha256 digest`, `writing manifest` et `success`. Quittez avec Ctrl+C.*

3. Ouvrez l'`Url` de la tâche 1 dans le navigateur, en `http://`. Saisissez votre code d'accès en haut à droite, puis posez une question. *Attendu : la page de discussion répond, sans que vous ayez tapé une seule commande d'installation. La réponse s'écrit lentement : comptez 20 à 30 secondes pour une phrase.*

### Tâche 3 — Lire le modèle et la console

1. Console **CloudFormation** > pile `llm-lab` > onglets **Events**, **Resources**, **Parameters**, **Outputs**.
2. Ouvrez `infra/stack.yaml` sur GitHub et retrouvez, pour chaque réglage que l'on ferait à la main en créant l'instance dans la console EC2, la ligne qui le remplace.

| Réglage fait à la main dans la console | Ligne du modèle |
| --- | --- |
| Instance type `t3.large` | `InstanceType: !Ref InstanceType` |
| Allow HTTP traffic | `WebSecurityGroup`, port 80 |
| 30 GiB gp3 | `BlockDeviceMappings` |
| IAM instance profile | `IamInstanceProfile: LabInstanceProfile` |
| Commandes tapées en `root` | `UserData` |

3. Dans `UserData`, repérez la ligne `until docker compose exec -T ollama ollama list; do sleep 2; done`. À quoi sert-elle ? Indice : juste après `docker compose up`, Ollama n'est pas encore prêt à répondre.

### Tâche 4 — Changer un paramètre (facultatif)

On passe l'instance sur une `m7i.large`, environ 1,5 fois plus rapide, en modifiant un seul paramètre de la pile.

1. Dans CloudShell, depuis le dossier `llm-lab` de la tâche 1 :

```bash
aws cloudformation deploy --stack-name llm-lab --template-file infra/stack.yaml \
  --parameter-overrides InstanceType=m7i.large
```

*Attendu, après 1 à 2 minutes : `Successfully created/updated stack - llm-lab`. Les paramètres que vous ne citez pas, comme le code d'accès et l'adresse du dépôt, gardent leur valeur.*

2. Console **CloudFormation** > pile `llm-lab` > onglet **Events**. *Attendu : `LlmInstance` passe à `UPDATE_IN_PROGRESS`, puis `UPDATE_COMPLETE`. Pour changer le type, CloudFormation arrête l'instance, la modifie et la redémarre ; le détail n'apparaît pas dans les événements.*
3. Relisez la sortie de la pile.

```bash
aws cloudformation describe-stacks --stack-name llm-lab \
  --query "Stacks[0].Outputs" --output table
```

*Attendu : une nouvelle `Url`. L'adresse publique change à chaque redémarrage ; ici, la sortie est à jour, parce que c'est CloudFormation qui a redémarré l'instance.*

4. Ouvrez la nouvelle adresse. *Attendu : l'interface répond environ 2 minutes après le lancement de la commande, sans aucune intervention sur l'instance : les conteneurs redémarrent seuls.*
5. Revenez à une `t3.large` avec la même commande et `InstanceType=t3.large` : les durées des fiches suivantes sont données pour ce type, et une `m7i.large` coûte environ 20 % de plus par heure.

### Point de contrôle

- [ ] La pile `llm-lab` est à l'état `CREATE_COMPLETE` ou `UPDATE_COMPLETE`.
- [ ] L'interface répond à l'adresse donnée par la sortie `Url`.

### Questions de synthèse

1. Le modèle ne crée aucun rôle IAM. Pourquoi, dans le Learner Lab ?
2. Le code d'accès est déclaré `NoEcho`. Que cache cette option, et que ne cache-t-elle pas ? Indice : `sudo cat /opt/llm/.env` sur l'instance.
3. Citez deux avantages d'une pile par rapport à une installation faite à la main.

### Si ça bloque

| Symptôme | Remède |
| --- | --- |
| Pile en `ROLLBACK_COMPLETE` | Lire la première ligne rouge de l'onglet **Events** ; supprimer la pile avant de relancer |
| La page répond mais l'en-tête dit « modèle absent » après 10 minutes | Lire la fin de `/var/log/llm-lab-setup.log` ; relancer à la main `cd /opt/llm && sudo docker compose exec ollama ollama pull llama3.2:3b` |
| La page ne répond pas après 10 minutes | Lire `/var/log/llm-lab-setup.log` : une erreur de clonage signale un dépôt privé ou une URL fausse |
| `Parameter validation failed` sur `AccessCode` | Le code doit compter au moins 6 caractères |

**📸 Rendu** : la sortie de `describe-stacks` (tâche 1), et l'interface qui répond à une question.

## Étape 3 — Lab 5 : le pipeline CI/CD

**Durée** : 75 min · **Prérequis** : étape 2 terminée, pile `llm-lab` en service, dépôt ECR `llm-app` · **Objectif** : chaque `git push` sur `main` lance les tests, construit une image dans ECR, la déploie et vérifie la version en service.

Le pipeline a deux étages. Les tests tournent sur une machine de GitHub, sans aucun accès à AWS. Le déploiement tourne sur un exécuteur (« runner ») installé sur votre instance : il hérite des droits du rôle de l'instance, donc aucune clé AWS n'est stockée dans GitHub.

### Tâche 1 — Installer l'exécuteur GitHub sur l'instance

1. GitHub > votre dépôt `llm-lab` > **Settings** > **Actions** > **Runners** > **New self-hosted runner**. Choisissez **Linux** et **x64**. Gardez la page ouverte.
2. Connectez-vous à l'instance `llm-lab` par Session Manager, puis prenez l'identité `ec2-user`.

```bash
sudo -iu ec2-user
```

*Attendu : l'invite devient `[ec2-user@ip-... ~]$`.*

3. Copiez-collez, une par une, les commandes du bloc **Download** de la page GitHub. La commande de vérification qui contient `shasum -a 256 -c` répond `shasum: command not found` : ce programme n'existe pas sur Amazon Linux 2023. Ignorez cette erreur, ou remplacez `shasum -a 256 -c` par `sha256sum -c` pour obtenir `OK`.
4. Copiez-collez la commande `./config.sh --url ... --token ...` du bloc **Configure**. Validez chaque question par Entrée pour garder les valeurs par défaut. *Attendu : `Connected to GitHub`, `Runner successfully added` et `Settings Saved`.*
5. Installez l'exécuteur comme service, pour qu'il redémarre avec l'instance.

```bash
sudo ./svc.sh install ec2-user
sudo ./svc.sh start
```

*Attendu : une ligne `Active: active (running)`. Sur la page **Runners** de GitHub, l'exécuteur apparaît avec l'état **Idle**.*

N'exécutez pas la commande `./run.sh` proposée par GitHub : le service la remplace.

### Tâche 2 — Activer le pipeline

1. GitHub > ouvrez `pipeline/ci-cd.yml` > bouton **Copy raw file**.
2. Revenez à la racine du dépôt > **Add file** > **Create new file**. Dans le nom, tapez `.github/workflows/ci-cd.yml` : chaque `/` crée un dossier. Collez le contenu.
3. Cliquez **Commit changes...**, puis **Commit changes**, directement sur `main`.
4. Onglet **Actions** : ouvrez l'exécution en cours. *Attendu : la tâche `test` passe au vert en 25 à 35 secondes, puis `deploy` en 15 secondes environ. Dépliez sa dernière étape : elle affiche « Version abc1234 en service », où `abc1234` est l'identifiant de votre commit.*
5. Rechargez l'interface web. *Attendu : l'en-tête affiche la même version à 7 caractères que le pipeline.*

### Tâche 3 — Livrer une modification

1. GitHub > `app/static/index.html` > crayon **Edit this file**.
2. Tout en haut du fichier, sur la ligne `<title>…</title>`, ajoutez votre prénom juste avant `</title>`, par exemple `<title>LLM Lab 5DS PRÉNOM</title>`. Gardez « LLM Lab » au début : un test le vérifie. Puis **Commit changes**.
3. Suivez l'onglet **Actions**, puis rechargez la page web. *Attendu, environ une minute après le commit : l'onglet du navigateur affiche le nouveau titre, et l'en-tête de la page un nouveau numéro de version, sans aucune commande sur l'instance.*
4. Console ECR > `llm-app`. *Attendu : une image par commit déployé, étiquetée par son identifiant, en plus de `v1`.*

### Tâche 4 — Voir le pipeline bloquer une erreur

1. Notez la version affichée par l'interface web.
2. Dans `app/main.py`, remplacez `MAX_MESSAGES, MAX_CARACTERES = 20, 4000` par `MAX_MESSAGES, MAX_CARACTERES = 20, 400000`, puis **Commit changes**.
3. Onglet **Actions**. *Attendu : `test` échoue (croix rouge) et `deploy` est ignoré (icône grise). Dans le journal de `test` :*

```
FAILED tests/test_api.py::test_message_trop_long - AssertionError: assert 200 == 422
1 failed, 11 passed
```

4. Rechargez la page web. *Attendu : la version en service n'a pas changé.*
5. Remettez `4000`, validez, et vérifiez que le pipeline repasse au vert et déploie une nouvelle version.

### Tâche 5 — Revenir à une version précédente

1. Onglet **Actions** > ouvrez l'exécution verte de la tâche 2 > **Re-run all jobs** > **Re-run jobs**.
2. Rechargez la page web. *Attendu : l'onglet retrouve l'ancien titre, sans votre prénom, et l'en-tête l'ancien numéro de version.*
3. Relancez de la même façon l'exécution la plus récente pour revenir à la dernière version. *Attendu : votre prénom revient dans le titre de l'onglet.*

### Point de contrôle

- [ ] L'exécuteur est **Idle** dans GitHub.
- [ ] Un commit sur `main` a changé la version affichée par l'interface.
- [ ] Un commit qui casse un test n'a pas été déployé.

### Questions de synthèse

1. Quelle étape du pipeline est de l'intégration continue, laquelle du déploiement continu ?
2. Pourquoi ne pas avoir collé les identifiants AWS du Learner Lab dans les secrets GitHub ?
3. La dernière étape interroge `/api/health`. Que se passerait-il sans elle si le conteneur ne démarrait pas ?

### Si ça bloque

| Symptôme | Remède |
| --- | --- |
| `deploy` reste en attente (« Waiting for a runner ») | Instance arrêtée, ou service absent : `sudo ./svc.sh status` dans le dossier `actions-runner` |
| `config.sh` : jeton expiré | Le jeton dure 1 heure : recharger la page **New self-hosted runner** |
| `Must not run with sudo` | Vous êtes `root` : tapez `exit`, puis `sudo -iu ec2-user` |
| `permission denied` sur le socket Docker | L'exécuteur doit être installé pour `ec2-user` : `sudo ./svc.sh uninstall`, puis reprendre l'étape 5 |
| `name unknown: The repository with name 'llm-app' does not exist in the registry`, ou `RepositoryNotFoundException` | Le dépôt ECR `llm-app` n'existe pas : vous avez sauté la tâche 0 de l'étape 2, ou il a été supprimé. Dans CloudShell : `aws ecr create-repository --repository-name llm-app --region us-east-1`, puis **Actions** > l'exécution en échec > **Re-run jobs** > **Re-run failed jobs** |

**📸 Rendu** : l'historique de l'onglet **Actions**, avec l'exécution rouge de la tâche 4 (test en échec, `deploy` ignoré) et les exécutions vertes.

## Étape 4 — Lab 6 : spécialiser l'assistant

**Durée** : 45 à 60 min · **Prérequis** : étape 3 terminée · **Objectif** : remplacer le modèle généraliste par un modèle affiné sur les informations de l'École Polytechnique de Sousse, le déployer sur votre instance et mesurer le gain.

### Le principe

Un modèle généraliste ne connaît pas votre école : interrogé sur son adresse ou ses frais, il invente. Le **fine-tuning** lui fait apprendre ces informations à partir d'exemples question-réponse. La méthode utilisée, **LoRA**, n'entraîne que 0,75 % des paramètres du modèle.

L'entraînement demande une carte graphique, que le Learner Lab n'offre pas. Il a donc été fait en dehors d'AWS, et vous partez du résultat : un fichier `eps-assistant-q4_k_m.gguf` de 2 Go, mis à disposition par l'enseignant sur Google Drive. Pour l'entraîner vous-même sur votre poste, suivez la partie B du « Guide local » (`docs/guide-local-fine-tuning.md` dans votre dépôt).

[![Ouvrir dans Colab](https://colab.research.google.com/assets/colab-badge.svg)](https://colab.research.google.com/github/nevermind78/llm-lab/blob/main/finetune/fine_tuning_colab.ipynb)

**Votre propre assistant, sur le sujet de votre choix** : ouvrez le notebook [Google Colab](https://colab.research.google.com/github/nevermind78/llm-lab/blob/main/finetune/fine_tuning_colab.ipynb) (`finetune/fine_tuning_colab.ipynb`). Il entraîne le modèle sur la carte graphique gratuite de Colab, dépose le fichier GGUF dans votre Google Drive, puis affiche les commandes de ce lab adaptées à votre modèle : votre identifiant Drive à la tâche 2, votre nom de modèle à la tâche 3, votre prompt système à la tâche 4.

Mesures faites pendant la préparation, sur 58 questions jamais vues à l'entraînement :

| Modèle | Informations retrouvées | Réponses correctes à plus de 80 % |
| --- | --- | --- |
| `llama3.2:3b` (modèle actuel) | 20 % | 0 sur 58 |
| `eps-assistant` (modèle affiné) | 87 % | 49 sur 58 |

### Tâche 1 — Interroger le modèle actuel

1. Ouvrez votre interface web (adresse **Public IPv4 DNS** de l'instance `llm-lab`, en `http://`) et saisissez votre code d'accès.
2. Posez la question : « Quelle est l'adresse de l'École Polytechnique de Sousse ? » *Attendu : une adresse inventée. Pendant la préparation, le modèle a répondu « Rue de la République, 8018 Sousse », qui est fausse.*
3. Notez la réponse : vous la comparerez à la tâche 4.

### Tâche 2 — Télécharger le modèle affiné sur l'instance

1. Console EC2 > instance `llm-lab` > **Connect** > **Session Manager** > **Connect**, puis passez administrateur et placez-vous dans le dossier de l'application.

```bash
sudo -i
cd /opt/llm
ls finetune
```

*Attendu : `ls` liste notamment `creer_modele.sh`, `env-eps.exemple`, `evaluer.py` et `test.jsonl`. Si vous lisez `No such file or directory`, votre dépôt est antérieur à l'ajout du fine-tuning : voyez « Si ça bloque ».*

2. Téléchargez le modèle affiné **de l'enseignant** depuis Google Drive. Cette tâche est la même pour tous : vous n'avez pas besoin d'avoir fait le notebook Colab, ni d'avoir un compte Google. La variable `ID` est l'identifiant du fichier sur Drive, la partie de son lien de partage située entre `/d/` et `/view`. Gardez celui indiqué ci-dessous : il désigne le modèle de l'enseignant.

```bash
ID=1kQEEPJPb_2AB_degK7UmEkbb0wXiBhPh
curl -L -o /tmp/eps-assistant.gguf \
  "https://drive.usercontent.google.com/download?id=$ID&export=download&confirm=t"
```

*Attendu : une barre de progression, puis le retour à l'invite. Pendant le test, le téléchargement a pris 25 secondes.*

3. Vérifiez le fichier.

```bash
ls -lh /tmp/eps-assistant.gguf
head -c 4 /tmp/eps-assistant.gguf; echo
```

*Attendu : une taille de `1.9G`, puis le mot `GGUF`. Si vous lisez une petite taille et `<!do` ou `<htm`, vous avez reçu une page web au lieu du modèle : voyez « Si ça bloque ».*

### Tâche 3 — Créer le modèle dans Ollama

1. Copiez le fichier et le script de création dans le conteneur Ollama, puis lancez le script.

```bash
docker compose cp /tmp/eps-assistant.gguf ollama:/tmp/eps-assistant.gguf
docker compose cp finetune/creer_modele.sh ollama:/tmp/creer_modele.sh
docker compose exec ollama sh /tmp/creer_modele.sh
```

*Attendu, après 30 secondes environ : deux lignes `Copied ...`, puis `success` et la liste des modèles :*

```
NAME                    ID              SIZE      MODIFIED
eps-assistant:latest    450ac550a2b6    2.0 GB    Less than a second ago
llama3.2:3b             a80c4f17acd5    2.0 GB    ...
```

2. Supprimez la copie devenue inutile, puis vérifiez l'espace disque.

```bash
rm /tmp/eps-assistant.gguf
df -h /
```

*Attendu : une ligne `/dev/nvme0n1p1   30G   12G   19G  40% /` ou proche : il reste largement de la place.*

Le script `creer_modele.sh` reprend le gabarit de prompt de `llama3.2:3b`. C'est ce même gabarit qui a servi pendant l'entraînement : sans lui, le modèle affiné répondrait mal.

### Tâche 4 — Basculer l'application sur le modèle affiné

1. Changez le modèle dans le fichier de configuration et ajoutez le prompt système de l'assistant de l'école, sans toucher au code d'accès ni à l'image.

```bash
sed -i 's|^MODEL=.*|MODEL=eps-assistant|' .env
grep -q '^SYSTEM_PROMPT=' .env || grep '^SYSTEM_PROMPT=' finetune/env-eps.exemple >> .env
cat .env
```

*Attendu : quatre lignes : `MODEL=eps-assistant`, votre `ACCESS_CODE`, l'`APP_IMAGE` déployée par le pipeline, et `SYSTEM_PROMPT="Tu es l'assistant de Polytechnique Sousse ..."`.*

2. Redémarrez l'API avec cette configuration et vérifiez-la.

```bash
docker compose up -d --no-build
curl -s localhost/api/health
```

*Attendu : `Container llm-app-1 Started`, puis `{"ok":true,"version":"...","modele":"eps-assistant","modele_pret":true}`. La version n'a pas changé : l'image est la même, seule la configuration a changé.*

3. Rechargez l'interface web et posez ces questions. *Attendu : l'en-tête affiche « eps-assistant · modèle prêt », et les réponses ci-dessous. Comptez environ 25 secondes par réponse : c'est ce qui a été mesuré pendant le test.*

| Question | Réponse attendue |
| --- | --- |
| Quelle est l'adresse de l'École Polytechnique de Sousse ? | Route Ceinture Sahloul, Entrée Kalaa Sghira, 4021 Sousse, Tunisie |
| Combien coûte le cycle ingénieur pour un étudiant tunisien ? | 7 849 DT par an en 2026/2027, en trois tranches de 3 250, 2 700 et 1 899 DT |
| Quels sont les parcours en génie informatique ? | Génie Logiciel, Data Science & IA, Business Intelligence, Cybersécurité, Internet of Things |
| Explique le cloud en une phrase. | Une réponse générale correcte : le modèle n'a pas oublié le reste |

### Tâche 5 — Mesurer le gain

Le script `evaluer.py` pose les mêmes questions de test aux deux modèles et calcule le **rappel** : la part des mots importants de la réponse de référence retrouvés dans la réponse du modèle. On le lance dans le conteneur de l'API, qui contient déjà Python.

```bash
docker compose run --rm -v /opt/llm/finetune:/f -w /f app \
  python evaluer.py llama3.2:3b eps-assistant --url http://ollama:11434 --n 5
```

*Attendu, après 4 minutes environ : deux lignes de ce type. Le rappel du modèle de base varie selon les questions tirées ; le modèle affiné doit le dépasser nettement. Sortie obtenue pendant le test :*

```
llama3.2:3b                  rappel moyen  41.8 % · réponses à plus de 80 % : 0/5 · 2.6 tokens/s · 165 s
eps-assistant                rappel moyen 100.0 % · réponses à plus de 80 % : 5/5 · 2.8 tokens/s · 71 s
Détail des réponses dans evaluation.json
```

Notez les deux rappels. Le détail des réponses est dans `/opt/llm/finetune/evaluation.json` : lisez-le avec `cat finetune/evaluation.json`.

Pendant l'évaluation, les deux modèles sont chargés en même temps : la mémoire utilisée a culminé à 5,6 Go sur 7,8 pendant le test. Vous pouvez le vérifier pendant que le script tourne, dans un second onglet Session Manager, avec `free -h`.

### Tâche 6 — Chercher les limites

Le modèle affiné n'est pas fiable à 100 %. Posez-lui ces questions dans l'interface : elles l'ont mis en défaut pendant la préparation.

| Question | Ce qui s'est passé pendant la préparation |
| --- | --- |
| Est-ce qu'il y a un internat à l'EPS ? | Il a affirmé qu'un foyer existe, alors qu'il devait dire qu'il ne sait pas |
| Quelles sont les dates limites des tranches ? | Il a inventé des dates, sept lors d'un essai et quatre lors d'un autre, au lieu des deux vraies (31 décembre et 31 mars) |
| J'ai une licence, puis-je intégrer le cycle ingénieur ? | Il a répondu sur le Master 1, une question voisine |

### Tâche 7 — Vérifier que le pipeline garde le modèle

1. GitHub > onglet **Actions** > dans la liste de gauche, **ci-cd** > bouton **Run workflow** > **Run workflow**. Le pipeline repart, sans aucun commit.
2. Suivez l'exécution jusqu'au vert, puis rechargez l'interface. *Attendu : toujours « eps-assistant » dans l'en-tête.*

Le pipeline ne remplace que l'image (`APP_IMAGE`) dans `.env` : le choix du modèle et le prompt système restent ceux de l'instance.

### Point de contrôle

- [ ] L'en-tête de l'interface affiche « eps-assistant · modèle prêt ».
- [ ] L'assistant donne la bonne adresse de l'école.
- [ ] Vous donnez deux chiffres : le rappel du modèle de base et celui du modèle affiné.
- [ ] Vous avez trouvé au moins une question où le modèle affiné invente.

### Questions de synthèse

1. Pourquoi évaluer sur des formulations différentes de celles de l'entraînement ?
2. Le modèle affiné pèse 2 Go, comme le modèle de base, et répond à la même vitesse. Pourquoi ?
3. Où sont rangés le modèle et le choix du modèle : dans l'image ECR, sur le disque de l'instance, ou dans le dépôt GitHub ? Que se passe-t-il si la pile CloudFormation est recréée ?
4. Les frais changeront l'an prochain. Que faudra-t-il refaire ? Citez une approche qui éviterait de réentraîner le modèle. Attendu : une recherche documentaire (RAG), qui fournit au modèle le texte à jour au moment de la question.

### Si ça bloque

| Symptôme | Remède |
| --- | --- |
| Le fichier téléchargé fait quelques Ko et commence par `<!do` ou `<htm` | Le fichier Drive n'est pas partagé publiquement, ou Google refuse le téléchargement (« Trop d'utilisateurs ont téléchargé ce fichier ») : prévenez l'enseignant, ou réessayez plus tard |
| `curl: (23) Failure writing output` ou `No space left on device` | Disque plein : `df -h /`, puis `docker image prune -f` pour retirer les anciennes images du pipeline |
| `docker compose` : `no configuration file provided` | Vous n'êtes pas dans `/opt/llm` : `cd /opt/llm` |
| `ls finetune` : `No such file or directory` | Votre dépôt a été créé avant l'ajout du fine-tuning. Récupérez les quatre fichiers utiles depuis le dépôt modèle : `mkdir -p finetune && cd finetune && for f in creer_modele.sh env-eps.exemple evaluer.py test.jsonl; do curl -fsSLO https://raw.githubusercontent.com/nevermind78/llm-lab/main/finetune/$f; done && cd ..` |
| `creer_modele.sh` : « Fichier ... introuvable dans le conteneur » | Refaites la première copie de la tâche 3 |
| En-tête : « eps-assistant · modèle absent » | Le modèle n'a pas été créé : `docker compose exec ollama ollama list`, puis refaites la tâche 3. Si `ollama list` montre bien `eps-assistant:latest` et que l'assistant répond, c'est votre `app/main.py` qui date d'avant le correctif : sur GitHub, dans `app/main.py`, remplacez `return any(m["name"] == MODEL for m in r.json().get("models", []))` par `return any(MODEL in (m["name"], m["name"].removesuffix(":latest")) for m in r.json().get("models", []))`, puis **Commit changes** : le pipeline déploie la correction |
| Réponses incohérentes ou qui ne s'arrêtent pas | Le modèle a été créé sans gabarit de prompt : refaites la tâche 3 avec `creer_modele.sh`, pas avec un `Modelfile` écrit à la main |
| `evaluer.py` : `Connection refused` | Gardez `--url http://ollama:11434` : dans le conteneur, Ollama ne s'appelle pas `localhost` |

**📸 Rendu** : l'en-tête « eps-assistant · modèle prêt », et les deux lignes de rappel de la tâche 5.

## Étape 5 — Lab 7 : la recherche documentaire (RAG)

**Durée** : 60 min · **Prérequis** : étape 4 terminée, assistant `eps-assistant` en service · **Objectif** : donner à l'assistant les documents de l'école au moment de chaque question, mesurer ce que cela change, puis mettre à jour ses connaissances sans réentraîner aucun modèle.

### Le principe

Au Lab 6, le modèle a **appris** les informations de l'école : pour en changer une, il faut le réentraîner. Le **RAG** (*Retrieval-Augmented Generation*, génération augmentée par la recherche) procède autrement : les informations restent dans un fichier texte, et l'application les **fournit** au modèle au moment de la question.

1. Au démarrage, l'application découpe le fichier `app/connaissances.md` en passages, un par paragraphe, et calcule pour chacun un **embedding** : un vecteur de nombres qui représente son sens. C'est un second modèle, `bge-m3`, qui fait ce calcul.
2. À chaque question, elle calcule l'embedding de la question et retient les 3 passages les plus proches, s'ils dépassent un **seuil de similarité** (0,45).
3. Elle ajoute ces passages au prompt système, avec la consigne de répondre à partir d'eux.

Le bas du schéma d'ensemble, en tête du sommaire de la formation, montre ce trajet étape par étape.

Le code est déjà dans votre dépôt, désactivé par défaut. Quatre réglages du fichier `.env` le pilotent :

| Réglage | Valeur par défaut | Rôle |
| --- | --- | --- |
| `RAG` | `0` | `1` active la recherche |
| `EMBED_MODEL` | `bge-m3` | Modèle d'embedding, servi par Ollama |
| `RAG_K` | `3` | Nombre de passages au plus |
| `RAG_SEUIL` | `0.45` | Similarité minimale d'un passage ; en dessous, il est écarté |

### Tâche 1 — Lire les connaissances et le code

1. Sur GitHub, ouvrez `app/connaissances.md`. *Attendu : un titre `##` par thème (« Identité et contact », « Formations », « Frais de scolarité 2026/2027 »…) et un paragraphe par information, 53 en tout. Les lignes qui commencent par `>` sont des notes, ignorées par l'application.*
2. Ouvrez `app/main.py` et repérez les fonctions `lire_passages`, `rechercher` et `consigne`. Répondez :
   - Quelle opération mathématique mesure la proximité entre la question et un passage ?
   - À quel endroit les passages sont-ils ajoutés aux messages envoyés au modèle ?
   - Que se passe-t-il si aucun passage ne dépasse le seuil ?

Si `app/connaissances.md` n'existe pas dans votre dépôt, voyez « Si ça bloque ».

### Tâche 2 — Installer le modèle d'embedding

Connectez-vous à l'instance `llm-lab` par Session Manager.

```bash
sudo -i
cd /opt/llm
docker compose exec ollama ollama pull bge-m3
docker compose exec ollama ollama list
```

*Attendu : un téléchargement d'environ 1,2 Go (11 secondes pendant le test), puis `success`. La liste montre `bge-m3:latest`, `eps-assistant:latest` et `llama3.2:3b`.*

### Tâche 3 — Activer le RAG avec le modèle d'origine

On commence avec `llama3.2:3b`, le modèle qui inventait l'adresse de l'école au Lab 6 : le RAG suffit-il, sans fine-tuning ?

1. Changez le modèle, activez la recherche, puis libérez la mémoire occupée par le modèle affiné du Lab 6.

```bash
sed -i 's|^MODEL=.*|MODEL=llama3.2:3b|' .env
grep -q '^RAG=' .env || echo 'RAG=1' >> .env
docker compose up -d --no-build
docker compose exec ollama ollama stop eps-assistant
```

*Attendu : `Container llm-app-1 Started`, et aucun message d'erreur.*

La dernière commande décharge `eps-assistant` de la mémoire, **sans le supprimer** : il reste installé, et Ollama le rechargera tout seul à la tâche 6, quand vous le remettrez dans `.env`. Sans elle, il resterait 5 minutes en mémoire, à côté de `llama3.2:3b` et de `bge-m3` : pendant le test, la mémoire utilisée est alors montée à 7,1 Go sur 7,8. Pour le vérifier :

```bash
docker compose exec ollama ollama list   # modèles installés : eps-assistant y est toujours
docker compose exec ollama ollama ps     # modèles en mémoire : eps-assistant n'y est plus
```

Ne confondez pas avec `ollama rm`, qui supprime un modèle.

2. Attendez que l'application ait calculé les embeddings des 53 passages (52 secondes pendant le test), puis vérifiez son état.

```bash
sleep 60
docker compose logs app | grep index
curl -s localhost/api/health; echo
```

*Attendu : une ligne `{"evenement": "index", "passages": 53, "duree_s": 52.2}` ou proche, puis :*

```json
{"ok":true,"version":"...","modele":"llama3.2:3b","modele_pret":true,"rag":true,"embedding":"bge-m3","embedding_pret":true,"passages":53}
```

Si `passages` vaut 0, l'index n'est pas encore prêt : attendez 30 secondes et relancez `curl`. L'index est recalculé à chaque redémarrage de l'application.

### Tâche 4 — Voir ce que la recherche trouve

La route `/api/recherche` montre les passages retenus pour une question, avec leur similarité. Remplacez `MON-CODE`.

```bash
CODE=MON-CODE
voir() {
  curl -s -G localhost/api/recherche --data-urlencode "q=$1" --data-urlencode "k=3" \
    -H "x-access-code: $CODE" | python3 -m json.tool --no-ensure-ascii
}
voir "Combien coûte le cycle ingénieur ?"
```

*Attendu : trois passages, du plus proche au moins proche. Le premier est le numéro 24, « Frais de scolarité 2026/2027 », avec une similarité d'environ 0,72.*

Essayez ensuite :

```bash
voir "Y a-t-il un club de robotique ?"
voir "Explique le cloud en une phrase."
```

*Attendu : pour le club, le passage 43 en tête (0,634 pendant le test). Pour le cloud, aucune similarité ne dépasse 0,45 (0,339 au plus pendant le test) : l'application ne donnera aucun passage au modèle, qui répondra avec ses connaissances générales.*

### Tâche 5 — Discuter avec l'assistant augmenté

1. Rechargez l'interface web. *Attendu : l'en-tête affiche « llama3.2:3b · modèle prêt · RAG prêt ».*
2. Posez ces questions. Sous chaque réponse, une ligne « Sources » liste les passages utilisés, avec leur similarité ; survolez-en un pour lire son texte. Comptez 30 à 70 secondes par réponse : le prompt s'allonge des passages, et le modèle d'origine écrit des réponses plus longues que le modèle affiné.

| Question | Réponse attendue | Sources attendues |
| --- | --- | --- |
| Où se trouve l'école ? | Route Ceinture Sahloul, Entrée Kalaa Sghira, 4021 Sousse | [2], [8], [1] |
| Combien coûte le cycle ingénieur pour un étudiant tunisien ? | 7 849 DT par an, en trois tranches | [24], [23], [26] |
| Y a-t-il un club de robotique ? | Le Club Polyrobots | [43], [42] |
| Explique le cloud en une phrase. | Une réponse générale | Aucune ligne « Sources » |

3. Comparez avec le Lab 6 : le modèle d'origine, qui inventait l'adresse, la donne maintenant juste, sans aucun entraînement.

### Tâche 6 — Mesurer, et comparer avec le fine-tuning

Le script `evaluer.py` peut interroger l'application elle-même, une fois avec la recherche et une fois sans. Il tourne dans le conteneur de l'API, et joint l'application par son nom de service, `app`.

```bash
docker compose run --rm -v /opt/llm/finetune:/f -w /f app \
  python evaluer.py --api http://app:8000 --code $CODE --n 5
```

*Attendu, après 5 à 6 minutes : deux lignes. La version avec RAG doit avoir un rappel nettement plus haut. Sortie obtenue pendant le test :*

```
llama3.2:3b avec RAG         rappel moyen  72.3 % · réponses à plus de 80 % : 2/5 · 40 s par réponse · 200 s
llama3.2:3b sans RAG         rappel moyen  43.0 % · réponses à plus de 80 % : 0/5 · 26 s par réponse · 129 s
```

Recommencez avec le modèle affiné du Lab 6, pour obtenir les quatre combinaisons :

```bash
sed -i 's|^MODEL=.*|MODEL=eps-assistant|' .env
docker compose up -d --no-build
docker compose exec ollama ollama stop llama3.2:3b
sleep 60
docker compose run --rm -v /opt/llm/finetune:/f -w /f app \
  python evaluer.py --api http://app:8000 --code $CODE --n 5
```

*Attendu, après 3 à 4 minutes : deux lignes. Pendant le test, le modèle affiné a obtenu 100 % avec et sans RAG sur ces 5 questions.*

Reportez vos quatre rappels dans un tableau : modèle d'origine ou affiné, avec ou sans RAG. Pour comparaison, voici les rappels obtenus sur les 58 questions pendant la préparation :

| | Sans RAG | Avec RAG |
| --- | --- | --- |
| `llama3.2:3b` (modèle d'origine) | 19 % | 59 % |
| `eps-assistant` (modèle affiné) | 89 % | 90 % |

Attention à la lecture de ces chiffres : le rappel compte les mots de la réponse de référence. Le modèle affiné a appris ces phrases mot pour mot, alors que le modèle d'origine reformule les passages qu'on lui donne. Ouvrez `finetune/evaluation.json` : une réponse juste mais reformulée y obtient un rappel moyen.

### Tâche 7 — Mettre à jour les connaissances sans réentraîner

L'école annonce sur son site une session d'examens de langue. L'assistant ne la connaît pas encore.

1. Dans l'interface, demandez : « Quand a lieu la session TEF Canada organisée à l'école ? » *Attendu : l'assistant ne sait pas, ou invente une date.*
2. Sur GitHub, ouvrez `app/connaissances.md`, cliquez le crayon **Edit**, et ajoutez à la fin du fichier, en laissant une ligne vide avant chaque bloc :

```markdown
## Événements

L'école organise une session d'examens TEF, TEF Canada, TEFAQ et DFP le 14 novembre 2026, de 8 h à 16 h.
```

3. Cliquez **Commit changes**, puis suivez l'onglet **Actions** jusqu'au vert (environ une minute pendant le test).
4. Vérifiez sur l'instance que l'application a relu le fichier. *Attendu : `"passages":54`. Si la valeur est 0, l'index est en cours de calcul : attendez une minute.*

```bash
curl -s localhost/api/health; echo
```

5. Reposez la question dans l'interface. *Attendu : une réponse comme « La session TEF Canada se tiendra le 14 novembre 2026, de 8 h à 16 h. », avec la source [54] « Événements » (similarité 0,72 pendant le test).*

Aucun modèle n'a été réentraîné : il a suffi de modifier un fichier texte et de laisser le pipeline redéployer.

### Point de contrôle

- [ ] L'en-tête de l'interface affiche « RAG prêt ».
- [ ] Une réponse sur les frais affiche ses sources, avec le passage [24].
- [ ] Vous donnez les rappels avec et sans RAG.
- [ ] L'assistant connaît la session TEF après votre modification de `connaissances.md`.

### Questions de synthèse

1. Comparez le fine-tuning du Lab 6 et le RAG : que faut-il refaire quand les frais changent ? Lequel des deux permet de citer ses sources ?
2. À quoi sert le seuil de 0,45 ? Que se passerait-il avec un seuil de 0 ? Avec un seuil de 0,9 ?
3. L'application ne cherche qu'à partir de la dernière question. Que se passe-t-il si l'on demande « Combien coûte le cycle ingénieur ? », puis « Et pour un étudiant étranger ? » ? Comment l'améliorer ?
4. Demandez « Est-ce qu'il y a un internat à l'EPS ? ». Aucun passage n'en parle, et pourtant le modèle peut inventer. Pourquoi la consigne ne suffit-elle pas ?

### Si ça bloque

| Symptôme | Remède |
| --- | --- |
| `app/connaissances.md` n'existe pas dans votre dépôt, ou `/api/health` ne contient pas `"rag"` | Votre dépôt a été créé avant l'ajout du RAG. Dans CloudShell : `git clone https://github.com/GITHUB/llm-lab.git && cd llm-lab`, `git remote add modele https://github.com/nevermind78/llm-lab.git`, `git fetch modele`, `git checkout modele/main -- app tests finetune docker-compose.yml`, `git config user.name "PRÉNOM"`, `git config user.email "GITHUB@users.noreply.github.com"`, `git commit -m "Récupérer le RAG"`, `git push`. Au mot de passe, collez un jeton GitHub (**Settings** > **Developer settings** > **Personal access tokens**, droit `repo`) |
| En-tête : « RAG sans embedding » | `bge-m3` n'est pas installé : refaites la tâche 2 |
| `"passages":0` après une minute | `docker compose logs app --tail 20` : la ligne `index_reporte` indique que l'index a échoué ; posez une question pour le relancer |
| Réponse « Échec : recherche impossible » | Ollama ne répond pas ou `bge-m3` est absent : `docker compose exec ollama ollama list` |
| `python3: No module named json.tool` ou caractères `é` | Retirez `--no-ensure-ascii` ; les accents s'afficheront codés, sans autre conséquence |
| `evaluer.py` : `Connection refused` | Gardez `--api http://app:8000` : dans le conteneur, l'application ne s'appelle pas `localhost` |
| Réponses très lentes, ou « erreur du serveur de modèle » | Mémoire saturée par trois modèles chargés : `docker compose exec ollama ollama ps`, puis `docker compose exec ollama ollama stop NOM` pour le modèle inutilisé, et `free -h` |
| Après le commit, `passages` vaut toujours 53 | Le pipeline n'a pas fini, ou a échoué : onglet **Actions**. Vérifiez aussi la ligne vide avant `## Événements` |

**📸 Rendu** : une réponse avec sa ligne « Sources », vos quatre rappels de la tâche 6, et la réponse sur la session TEF après votre commit de la tâche 7.

## Évaluation 1 — Registre de modèles et déploiement par le pipeline

Parties 1 à 5. Vous créez un registre de modèles dans S3, vous y publiez la version v1, puis vous faites déployer ce modèle par le pipeline.

### Partie 1 — Créer le registre de modèles dans S3

Un **bucket** S3 est un espace de stockage. Son nom doit être unique dans tout AWS : on y met votre numéro de compte. Le **versionnage** conserve chaque version d'un fichier, même remplacé.

1. Ouvrez **CloudShell** (console AWS, icône en haut).
2. Créez le bucket et activez le versionnage.

```bash
REGISTRE=llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text)
aws s3api create-bucket --bucket $REGISTRE --region us-east-1
aws s3api put-bucket-versioning --bucket $REGISTRE --versioning-configuration Status=Enabled
aws s3api get-bucket-versioning --bucket $REGISTRE
```

*Attendu : un bloc avec `"Location": "/llm-lab-modeles-COMPTE"` et `"BucketArn": "arn:aws:s3:::llm-lab-modeles-COMPTE"` après la création, puis `"Status": "Enabled"`.*

3. Console AWS > **S3** > **Buckets**. *Attendu : le bucket `llm-lab-modeles-COMPTE`, en `us-east-1`, avec le versionnage activé dans l'onglet **Properties**.*

**📸 Rendu** : la sortie de `get-bucket-versioning`.

### Partie 2 — Publier la version v1 dans le registre

La version v1 est le modèle de l'école du Lab 6. On le copie dans le registre depuis l'instance, qui a les droits d'écrire dans S3 grâce à son rôle `LabRole`.

1. Connectez-vous à l'instance `llm-lab` par **Session Manager**.

```bash
sudo -i
REGISTRE=llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text)
curl -L -o /opt/llm/v1.gguf "https://drive.usercontent.google.com/download?id=1kQEEPJPb_2AB_degK7UmEkbb0wXiBhPh&export=download&confirm=t"
sha256sum /opt/llm/v1.gguf
```

*Attendu, après une vingtaine de secondes : l'empreinte `08cf3dd18ab37ae4392fb490059ac1f1e30cf8935749f8a8d4a341b1cbf86d36  /opt/llm/v1.gguf`.*

2. Publiez le fichier dans le registre, puis supprimez la copie locale.

```bash
aws s3 cp /opt/llm/v1.gguf s3://$REGISTRE/eps-assistant/v1/model.gguf
rm /opt/llm/v1.gguf
aws s3 ls --recursive --human-readable s3://$REGISTRE/
```

*Attendu, après une vingtaine de secondes : une ligne `upload: …`, puis `1.9 GiB eps-assistant/v1/model.gguf`.*

Le fichier est rangé selon le schéma `NOM/VERSION/model.gguf`. Gardez ce schéma pour toutes vos versions.

**📸 Rendu** : la sortie de `aws s3 ls`.

### Partie 3 — Décrire le modèle dans le dépôt

Le fichier du modèle (2 Go) ne va pas dans Git. Le dépôt contient seulement sa **description** : nom, version, emplacement, empreinte et prompt système.

1. GitHub > votre dépôt > **Add file** > **Create new file**. Nom : `deploy/modele.env`.
2. Collez ce contenu, en remplaçant `COMPTE` par votre numéro de compte :

```
# Modèle déployé par le pipeline. Pour en changer : modifiez ce fichier, puis faites un commit.
MODEL_NOM=eps-assistant
MODEL_VERSION=v1
MODEL_S3=s3://llm-lab-modeles-COMPTE/eps-assistant/v1/model.gguf
MODEL_SHA256=08cf3dd18ab37ae4392fb490059ac1f1e30cf8935749f8a8d4a341b1cbf86d36
SYSTEM_PROMPT="Tu es l'assistant de Polytechnique Sousse (École Polytechnique de Sousse, Tunisie). Réponds en français, de façon concise et exacte. Si tu ne connais pas une information, dis-le et renvoie vers le service admission."
```

3. **Commit changes**. Le pipeline se lance et doit rester vert : il ne lit pas encore ce fichier.

### Partie 4 — Écrire le script de déploiement

1. **Add file** > **Create new file**. Nom : `deploy/deployer_modele.sh`. Collez :

```bash
#!/bin/bash
# Déploie le modèle décrit dans deploy/modele.env.
# Lancé par le pipeline (job deploy), depuis la racine du dépôt, sur l'instance.
set -euo pipefail

source deploy/modele.env
LLM_DIR=${LLM_DIR:-/opt/llm}                  # dossier de l'application sur l'instance
DEPOT=$(pwd)                                  # copie du dépôt préparée par le pipeline
NOM="$MODEL_NOM:$MODEL_VERSION"               # ex. eps-assistant:v1
FICHIER="$LLM_DIR/.modele-en-cours.gguf"      # sur le disque : /tmp est en mémoire vive sur Amazon Linux 2023
trap 'rm -f "$FICHIER"' EXIT                  # en cas d'échec, ne pas laisser 2 Go sur le disque

ollama() { (cd "$LLM_DIR" && docker compose exec -T ollama ollama "$@"); }

echo "== Modèle demandé : $NOM"
if ollama list | grep -q "^$NOM "; then
  echo "Déjà présent dans Ollama : rien à télécharger"
else
  echo "== 1/3 Téléchargement depuis le registre : $MODEL_S3"
  aws s3 cp "$MODEL_S3" "$FICHIER" --no-progress

  echo "== 2/3 Vérification de l'empreinte SHA-256"
  if ! echo "$MODEL_SHA256  $FICHIER" | sha256sum -c -; then
    rm -f "$FICHIER"
    echo "Empreinte différente : fichier corrompu, ou MODEL_SHA256 faux. Déploiement annulé."
    exit 1
  fi

  echo "== 3/3 Création dans Ollama"
  (cd "$LLM_DIR" && docker compose cp "$FICHIER" ollama:/tmp/modele.gguf \
                 && docker compose cp "$DEPOT/finetune/creer_modele.sh" ollama:/tmp/creer_modele.sh \
                 && docker compose exec -T ollama sh /tmp/creer_modele.sh /tmp/modele.gguf "$NOM")
  rm -f "$FICHIER"
fi

echo "== Bascule de l'application sur $NOM"
case "$SYSTEM_PROMPT" in *'"'*) echo "SYSTEM_PROMPT ne doit pas contenir de guillemet double"; exit 1;; esac
sed -i "s|^MODEL=.*|MODEL=$NOM|" "$LLM_DIR/.env"
sed -i '/^SYSTEM_PROMPT=/d' "$LLM_DIR/.env"
printf 'SYSTEM_PROMPT="%s"\n' "$SYSTEM_PROMPT" >> "$LLM_DIR/.env"
echo "Fichier .env mis à jour : l'étape suivante du pipeline redémarre l'application"
```

2. **Commit changes**.
3. Lisez le script et répondez dans `RENDU.md` :
   - Pourquoi le script ne télécharge-t-il rien quand le modèle est déjà dans Ollama ? Qu'est-ce que cela apporte pour un retour en arrière ?
   - Que se passe-t-il si `MODEL_SHA256` ne correspond pas au fichier téléchargé ? Le `.env` est-il modifié ?
   - Le modèle est créé sous le nom `eps-assistant:v1`, et non `eps-assistant`. Pourquoi est-ce utile ?

### Partie 5 — Brancher le script dans le pipeline

1. GitHub > ouvrez `.github/workflows/ci-cd.yml` > crayon **Edit**.
2. Remplacez **tout** le contenu par celui-ci. Deux changements par rapport au Lab 5 : une étape « Déployer le modèle », et une vérification qui contrôle aussi le modèle en service.

```yaml
name: ci-cd
on:
  push:
    branches: [main]
  workflow_dispatch:

jobs:
  test:                       # CI : machine fournie par GitHub, aucun accès à AWS
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
      - uses: actions/setup-python@v6
        with:
          python-version: "3.12"
      - run: pip install -r app/requirements.txt pytest
      - run: pytest -q

  deploy:                     # CD : exécuteur installé sur l'instance EC2, droits = rôle de l'instance
    needs: test
    runs-on: self-hosted
    env:
      AWS_DEFAULT_REGION: us-east-1
    steps:
      - uses: actions/checkout@v5
      - name: Construire l'image et la pousser dans ECR
        run: |
          COMPTE=$(aws sts get-caller-identity --query Account --output text)
          REGISTRE=$COMPTE.dkr.ecr.$AWS_DEFAULT_REGION.amazonaws.com
          IMAGE=$REGISTRE/llm-app:${GITHUB_SHA::7}
          aws ecr get-login-password | docker login --username AWS --password-stdin $REGISTRE
          docker build -t $IMAGE --build-arg APP_VERSION=${GITHUB_SHA::7} app
          docker push $IMAGE
          echo "IMAGE=$IMAGE" >> $GITHUB_ENV
      - name: Déployer le modèle décrit dans deploy/modele.env
        run: bash deploy/deployer_modele.sh
      - name: Déployer la nouvelle version
        run: |
          cp docker-compose.yml /opt/llm/docker-compose.yml
          sed -i "s|^APP_IMAGE=.*|APP_IMAGE=$IMAGE|" /opt/llm/.env
          cd /opt/llm && docker compose up -d --no-build
      - name: Vérifier que le service répond avec la bonne version et le bon modèle
        run: |
          source deploy/modele.env
          ATTENDU="\"version\":\"${GITHUB_SHA::7}\",\"modele\":\"$MODEL_NOM:$MODEL_VERSION\",\"modele_pret\":true"
          for i in $(seq 1 20); do
            if curl -fs localhost/api/health | grep -q "$ATTENDU"; then
              echo "Version ${GITHUB_SHA::7}, modèle $MODEL_NOM:$MODEL_VERSION en service"; exit 0
            fi
            sleep 3
          done
          echo "Le service ne répond pas avec la version et le modèle attendus :"; curl -s localhost/api/health; exit 1
```

3. **Commit changes**, puis onglet **Actions**. Ouvrez le job `deploy` et dépliez l'étape « Déployer le modèle ». *Attendu, après 2 à 3 minutes pour ce premier déploiement, dont une minute pour cette étape :*

```
== Modèle demandé : eps-assistant:v1
== 1/3 Téléchargement depuis le registre : s3://llm-lab-modeles-COMPTE/eps-assistant/v1/model.gguf
== 2/3 Vérification de l'empreinte SHA-256
/opt/llm/.modele-en-cours.gguf: OK
== 3/3 Création dans Ollama
success
== Bascule de l'application sur eps-assistant:v1
```

*La dernière étape affiche `Version abc1234, modèle eps-assistant:v1 en service`.*

4. Rechargez l'interface web. *Attendu : l'en-tête affiche « eps-assistant:v1 · modèle prêt ». Posez une question sur l'école pour vérifier.*

**📸 Rendu** : l'étape « Déployer le modèle » dépliée, et l'en-tête de l'interface.

## Évaluation 2 — Une version v2, et le retour arrière

Parties 6 et 7. Vous publiez un deuxième modèle, vous le déployez par un simple commit, puis vous revenez à l'ancien.

### Partie 6 — Publier une version v2 dans le registre

Il vous faut un deuxième modèle, différent de v1, pour la suite. Deux voies :

- **Voie A, votre propre assistant entraîné dans Colab** : elle demande un compte Google et la carte graphique gratuite de Colab, et elle seule donne droit au **bonus B** ;
- **Voie B, le modèle Colab de l'enseignant** : sans Colab ni compte Google, tout se fait sur votre instance. Elle permet d'obtenir toutes les notes de l'évaluation, y compris le bonus A ; seul le bonus B lui est fermé.

#### Voie A — Votre propre assistant, entraîné dans Colab

1. Choisissez un sujet qui vous est propre : un club, une association, un métier, un lieu, un loisir. Les informations doivent être exactes et publiques.
2. Ouvrez le notebook Colab depuis le bouton « Open in Colab » de la page d'accueil du dépôt du cours.
3. Suivez les étapes 0 à 6, avec :
   - `SOURCE = "perso"` et un `NOM_MODELE` à vous, par exemple `assistant-robotique` (minuscules, sans espace ni accent) ;
   - **au moins 20 faits** dans `MES_FAITS`, avec leurs 4 formulations et leur question de test, et au moins 3 refus dans `MES_REFUS`.
4. Faites l'étape 7 (fusion, conversion, compression). L'étape 8 est facultative. Faites aussi l'étape 9 (copie dans votre Google Drive) : c'est votre sauvegarde. Votre registre S3 reste dans le compte Learner Lab où vous l'avez créé, et si vous deviez changer de compte, c'est cette copie qui vous éviterait de réentraîner le modèle.
5. Faites l'**étape 10** du notebook, « Publier le modèle dans votre registre S3 », avec la version `v2`. Elle vous fait générer une URL d'envoi dans CloudShell, puis affiche le contenu de `deploy/modele.env` pour votre modèle : copiez-le en entier, jusqu'au guillemet `"` final.
6. **Ne fermez pas Colab tout de suite** : pour le bonus B, téléchargez d'abord le notebook exécuté (**Fichier** > **Télécharger** > **Télécharger le fichier .ipynb**).

*Attendu à l'étape 10 : `Envoi en cours…`, puis `Envoi : 1.9 Go en … s vers s3://llm-lab-modeles-COMPTE/NOM/v2/model.gguf`.*

#### Voie B — Le modèle Colab de l'enseignant

L'enseignant a entraîné dans Colab une seconde version de l'assistant de l'école. Elle est différente de v1 : son empreinte n'est pas la même. Vous la publiez dans votre registre sous le nom `mon-assistant`, version `v2`.

1. Sur l'instance `llm-lab` (Session Manager) :

```bash
sudo -i
REGISTRE=llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text)
curl -L -o /opt/llm/v2.gguf "https://drive.usercontent.google.com/download?id=16ilyzPGJ2xw_568YbYY-nm3kkQiP41Iy&export=download&confirm=t"
sha256sum /opt/llm/v2.gguf
aws s3 cp /opt/llm/v2.gguf s3://$REGISTRE/mon-assistant/v2/model.gguf
rm /opt/llm/v2.gguf
```

*Attendu, en une minute environ : l'empreinte `1c66c4ac937f76944c3869f77be4f8bb3ec16ecbe4d4655494d175ea97e9bc02  /opt/llm/v2.gguf`, puis une ligne `upload: …`.*

2. Pour la partie 7, voici le contenu de `deploy/modele.env`. Remplacez seulement `COMPTE` :

```
# Modèle déployé par le pipeline. Pour en changer : modifiez ce fichier, puis faites un commit.
MODEL_NOM=mon-assistant
MODEL_VERSION=v2
MODEL_S3=s3://llm-lab-modeles-COMPTE/mon-assistant/v2/model.gguf
MODEL_SHA256=1c66c4ac937f76944c3869f77be4f8bb3ec16ecbe4d4655494d175ea97e9bc02
SYSTEM_PROMPT="Tu es l'assistant de Polytechnique Sousse (École Polytechnique de Sousse, Tunisie). Réponds en français, de façon concise et exacte. Si tu ne connais pas une information, dis-le et renvoie vers le service admission."
```

#### Pour les deux voies

Dans CloudShell, vérifiez que le registre contient vos deux versions :

```bash
aws s3 ls --recursive --human-readable s3://llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text)/
```

*Attendu : deux lignes de 1.9 GiB, `eps-assistant/v1/model.gguf` et `NOM/v2/model.gguf` (ou `mon-assistant/v2/model.gguf` pour la voie B).*

**📸 Rendu** : la voie choisie, et la sortie de `aws s3 ls`.

### Partie 7 — Déployer v2 par un commit, puis revenir en arrière

1. GitHub > `deploy/modele.env` > **Edit**. Remplacez tout le contenu par le bloc de la partie 6 : celui affiché par l'étape 10 du notebook (voie A), ou celui donné dans la fiche (voie B). Puis **Commit changes**. Vérifiez que la dernière ligne se termine bien par un guillemet `"` : il manque souvent à la copie.
2. Onglet **Actions**. *Attendu, après 3 minutes environ : l'étape « Déployer le modèle » télécharge, vérifie (`OK`) et crée `NOM:v2` ; la dernière étape affiche `modèle NOM:v2 en service`.*
3. Rechargez l'interface et posez des questions : sur votre sujet pour la voie A, sur l'école pour la voie B. *Attendu : l'en-tête affiche « NOM:v2 » (voie A) ou « mon-assistant:v2 » (voie B).*
4. **Retour arrière** : onglet **Actions** > l'exécution du commit de la partie 5 > **Re-run all jobs**. *Attendu : l'étape « Déployer le modèle » affiche `Déjà présent dans Ollama : rien à télécharger`, et l'interface revient à « eps-assistant:v1 » en moins d'une minute.*
5. Relancez de la même façon l'exécution la plus récente pour revenir à v2.

**📸 Rendu** : les deux journaux de « Déployer le modèle » (premier déploiement de v2, puis retour à v1 sans téléchargement), et l'interface avec votre v2.

## Évaluation 3 — Interface et questions

Parties 8 et 9.

### Partie 8 — Personnaliser l'interface

Toutes les modifications se font dans `app/static/index.html`, sur GitHub (crayon **Edit**). Regroupez-les si vous voulez : chaque **Commit changes** redéploie l'application. Après chaque déploiement, rechargez la page avec **Ctrl + F5**.

**Ne modifiez pas** les identifiants `id="…"` (`fil`, `saisie`, `question`, `envoyer`, `code`, `etat`) : le code JavaScript en a besoin.

#### 8.1 — La couleur principale

Dans `<style>`, la première ligne définit des **variables CSS**. `--accent` colore vos messages et le bouton. Remplacez `--accent: #2563eb;` par une couleur de votre choix, par exemple `#0f766e` (vert canard), `#7c3aed` (violet), `#b91c1c` (rouge) ou `#ea580c` (orange).

*Attendu : vos messages et le bouton « Envoyer » prennent la nouvelle couleur.*

#### 8.2 — Un bandeau coloré avec un sous-titre

1. Remplacez la ligne qui commence par `header {` par :

```css
  header { padding: 12px 16px; border-bottom: 1px solid var(--bord); display: flex; gap: 12px; align-items: center; flex-wrap: wrap; background: var(--accent); color: #fff; }
```

2. Juste sous la ligne `header h1 { … }`, ajoutez :

```css
  header h1 small { font-size: 13px; font-weight: 400; opacity: .8; margin-left: 8px; }
  header input { background: #fff; color: #111; border: 0; }
```

3. Dans le `<h1>` de la page, juste avant `</h1>`, ajoutez un sous-titre : ` <small>l'assistant de l'école</small>`.

*Attendu : un bandeau de la couleur principale, avec le titre, le sous-titre et le champ du code sur fond blanc.*

#### 8.3 — Des bulles de discussion

Remplacez les trois lignes `.msg`, `.user` et `.assistant` par :

```css
  .msg { padding: 10px 14px; border-radius: 18px; margin: 8px 0; white-space: pre-wrap; overflow-wrap: anywhere; box-shadow: 0 1px 3px #0002; }
  .user { background: var(--accent); color: #fff; margin-left: 15%; border-bottom-right-radius: 4px; }
  .assistant { border: 1px solid var(--bord); margin-right: 15%; background: #8881; border-bottom-left-radius: 4px; }
```

*Attendu : des bulles plus arrondies, ombrées, avec un coin pointu du côté de leur auteur.*

#### 8.4 — Un message d'accueil

Tout en bas du fichier, juste avant la ligne `etat(); setInterval(etat, 15000);`, ajoutez :

```js
bulle('assistant', "Bonjour ! Je réponds à vos questions sur l'école. Saisissez votre code d'accès en haut à droite, puis posez votre question.");
```

Adaptez le texte à votre assistant. *Attendu : ce message s'affiche à l'ouverture de la page. Il n'est pas envoyé au modèle.*

#### 8.5 — Le titre de l'onglet, et un test qui casse

1. Remplacez le texte entre `<title>` et `</title>` par `Assistant de PRÉNOM`, puis **Commit changes**.
2. Onglet **Actions**. *Attendu : le job `test` échoue sur `test_page_accueil`, et `deploy` est ignoré : le test vérifiait que la page contient « LLM Lab ».*
3. Corrigez le test : dans `tests/test_api.py`, remplacez `"LLM Lab" in r.text` par `"Assistant de" in r.text`, puis **Commit changes**. *Attendu : le pipeline repasse au vert et déploie votre nouveau titre.*

Un changement voulu de l'application doit s'accompagner de la mise à jour des tests qui le concernent : c'est le rôle de l'intégration continue de vous le rappeler.

#### 8.6 — Une modification de votre choix

Faites au moins une modification personnelle. Quelques pistes :

- **la police** : dans `body { … }`, remplacez `system-ui, sans-serif` par `Georgia, serif` ou `"Trebuchet MS", sans-serif` ;
- **le fond** : ajoutez `background: #f8fafc;` dans `body { … }`, et vérifiez le résultat en mode sombre ;
- **le mode sombre** : ajoutez, à la fin du `<style>`, `@media (prefers-color-scheme: dark) { :root { --accent: #14b8a6; } }` ;
- **la largeur** : changez `max-width: 800px` dans `main` et `form` ;
- **un pied de page** : ajoutez une ligne sous le formulaire, avec votre nom et celui de votre assistant.

**📸 Rendu** : une capture de l'interface avant la partie 8 et une après, et le journal du test en échec de 8.5.

### Partie 9 — Questions de synthèse

Répondez dans `RENDU.md`, en quelques lignes chacune.

1. Pourquoi le fichier du modèle n'est-il pas dans le dépôt Git ? Qu'est-ce qui y est à la place ?
2. À quoi sert l'empreinte SHA-256 ? Que se passerait-il si quelqu'un remplaçait le fichier dans S3 sans changer `deploy/modele.env` ?
3. Pour envoyer un modèle depuis Colab, l'étape 10 du notebook fait générer une URL d'envoi dans CloudShell, plutôt que de coller des identifiants AWS dans Colab. Pourquoi ? Si vous avez suivi la voie B, lisez cette étape dans le notebook, sans l'exécuter.
4. Le chemin S3 contient déjà la version (`v1`, `v2`). À quoi sert alors le versionnage du bucket ?
5. Pourquoi le retour à v1 a-t-il été si rapide ? Que faudrait-il prévoir si l'on déployait 20 versions successives ?

## Bonus

Deux bonus, cumulables : la partie 10 (bonus A, +1) et la preuve de votre fine-tuning (bonus B, +2). La note finale reste plafonnée à 20.

### Partie 10 (bonus A, +1) — Basculer en direct entre v1 et v2

**Pour ceux qui ont réussi les parties 5 et 7**, avec v1 et v2 déployées. Au lieu de passer par un commit et le pipeline, on bascule l'application d'un modèle à l'autre depuis l'instance, en quelques secondes, et on regarde l'interface changer sans la recharger.

#### 10.1 — Afficher sous chaque réponse le modèle qui l'a écrite

1. GitHub > `app/main.py` > **Edit**. Tout en bas, remplacez `headers={"X-Sources": entete})` par :

```python
headers={"X-Sources": entete, "X-Modele": MODEL})
```

2. GitHub > `app/static/index.html` > **Edit**. Remplacez la ligne qui commence par ``m.textContent = `${s.toFixed(1)} s`` par :

```js
    m.textContent = `${s.toFixed(1)} s · ${(reponse.length / s).toFixed(0)} caractères/s · ${r.headers.get('x-modele') || ''}`;
```

3. **Commit changes** après chaque fichier, puis attendez le pipeline vert. *Attendu : sous chaque réponse, la ligne de mesure se termine par le nom du modèle, par exemple `· mon-assistant:v2`.*

#### 10.2 — Deux profils de modèle

1. **Add file** > **Create new file** > `deploy/v1.env`. Collez le contenu de `deploy/modele.env` de la partie 3 (celui de `eps-assistant`, version `v1`).
2. **Add file** > **Create new file** > `deploy/v2.env`. Collez le contenu actuel de `deploy/modele.env` (votre v2).
3. **Commit changes**. Le pipeline ne lit que `deploy/modele.env` : rien ne change dans l'application.

#### 10.3 — Le script accepte un profil

GitHub > `deploy/deployer_modele.sh` > **Edit**. Remplacez la ligne `source deploy/modele.env` par :

```bash
source "${1:-deploy/modele.env}"              # profil à déployer : deploy/modele.env par défaut
```

**Commit changes**. Sans argument, le script lit toujours `deploy/modele.env` : le pipeline fonctionne comme avant.

#### 10.4 — Basculer en direct

1. Ouvrez l'interface web dans un onglet, et gardez-le visible.
2. Dans un autre onglet, connectez-vous à l'instance par **Session Manager**, puis récupérez la dernière version du dossier `deploy` dans `/opt/llm` :

```bash
sudo -i
cd /opt/llm
sudo -u ec2-user git fetch -q
sudo -u ec2-user git checkout -q origin/main -- deploy
ls deploy
```

*Attendu : `deployer_modele.sh  modele.env  v1.env  v2.env`.*

3. Basculez sur v1 :

```bash
bash deploy/deployer_modele.sh deploy/v1.env && docker compose up -d --no-build
```

*Attendu, en 2 à 3 secondes : `Déjà présent dans Ollama : rien à télécharger`, puis `Container llm-app-1 Started`. Sans recharger la page, l'en-tête passe à « eps-assistant:v1 » dans les 15 secondes : la page interroge `/api/health` toutes les 15 secondes.*

4. Posez une question. *Attendu : la réponse se termine par `· eps-assistant:v1`.*
5. Attendez une minute, puis rebasculez sur v2 et reposez la même question :

```bash
bash deploy/deployer_modele.sh deploy/v2.env && docker compose up -d --no-build
```

*Attendu : l'en-tête et la ligne sous la réponse indiquent votre v2.*

Pourquoi attendre une minute ? À chaque redémarrage, l'application recalcule l'index du RAG (environ 40 secondes sur une `t3.large`). Pendant ce calcul, Ollama est occupé, et une nouvelle bascule attend qu'il ait fini : elle peut alors prendre plus d'une minute.

#### 10.5 — Bascule directe ou bascule par commit ?

Faites un commit quelconque, par exemple une phrase ajoutée à `RENDU.md`, sans toucher à `deploy/modele.env`, puis regardez le modèle en service après le pipeline.

**📸 Rendu** : deux réponses à la même question, l'une signée v1, l'autre signée v2, et votre réponse à ces questions : quel modèle était en service après ce dernier commit, et pourquoi ? Pourquoi préfère-t-on, en production, la bascule par commit à la bascule directe ?

### Bonus B — Prouver votre fine-tuning dans Colab (+2)

**Seulement pour la voie A de la partie 6.** Une capture d'écran seule ne prouve pas grand-chose. Le bonus repose sur une **chaîne de preuves qui se recoupent** : la même empreinte SHA-256 doit apparaître à trois endroits indépendants, et elle doit être différente de celles des modèles fournis par l'enseignant.

#### B.1 — Déposer le notebook exécuté dans votre dépôt

1. Si ce n'est pas déjà fait, dans Colab : **Fichier** > **Télécharger** > **Télécharger le fichier .ipynb**. Le fichier contient toutes les sorties de vos cellules.
2. Sur GitHub : **Add file** > **Create new file**, nom `rendu/LISEZMOI.md`, contenu : `Notebook Colab exécuté, pour le bonus B.` Puis **Commit changes**. Cela crée le dossier `rendu`.
3. Ouvrez le dossier `rendu`, puis **Add file** > **Upload files**, déposez votre fichier `.ipynb`, et **Commit changes**.

Le notebook déposé doit montrer, dans ses sorties :

- `SOURCE = "perso"` et votre liste `MES_FAITS` ;
- les six lignes `époque`, avec une perte finale inférieure à 0,05 ;
- les rappels avant et après l'entraînement (étapes 4 et 6) ;
- la sortie de l'étape 10, avec l'emplacement S3 et la ligne `MODEL_SHA256=…`.

#### B.2 — Compléter `RENDU.md`

Ajoutez une section « Bonus B » avec :

1. l'empreinte `MODEL_SHA256` de votre v2, recopiée en texte ;
2. une capture de cette commande, dans CloudShell, qui montre la date de dépôt de votre modèle dans S3 :

```bash
aws s3api list-object-versions --bucket llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text) --prefix NOM/ --query "Versions[].[Key,LastModified,Size]" --output table
```

3. une capture de l'étape « Déployer le modèle » du pipeline de la partie 7, avec la ligne `/opt/llm/.modele-en-cours.gguf: OK` ;
4. une capture de l'interface qui répond à une question sur **votre** sujet, avec « NOM:v2 » dans l'en-tête.

#### Ce que l'enseignant vérifie

| Vérification | Où |
| --- | --- |
| La même empreinte figure dans la sortie de l'étape 10 du notebook, dans `deploy/modele.env` (historique Git de la partie 7) et dans `RENDU.md` | Dossier `rendu/`, historique de `deploy/modele.env`, `RENDU.md` |
| Le pipeline a vérifié cette empreinte sur le fichier de **votre** registre (`: OK`) | Onglet **Actions**, exécution de la partie 7 |
| L'empreinte est différente de celles des modèles fournis : `08cf3dd1…` (v1) et `1c66c4ac…` (voie B) | `deploy/modele.env` |
| Les faits du notebook correspondent aux réponses de l'interface | Notebook et capture de l'interface |
| Les dates se suivent : entraînement, dépôt dans S3, commit de la partie 7 | Notebook, `list-object-versions`, historique Git |

## État final, aide et nettoyage

### État final attendu de votre dépôt

À la fin, votre dépôt a la même structure que le dépôt de référence de l'enseignant. Par rapport au dépôt du cours, il contient :

| Fichier | Ce qui a changé | Où |
| --- | --- | --- |
| `.github/workflows/ci-cd.yml` | Le pipeline, avec l'étape « Déployer le modèle » et la vérification de la version et du modèle | Étape 3, puis partie 5 |
| `deploy/modele.env` | La description de la version v2 en service | Parties 3 et 7 |
| `deploy/deployer_modele.sh` | Le script de déploiement, qui accepte un profil | Partie 4, puis partie 10 |
| `deploy/v1.env`, `deploy/v2.env` | Les deux profils de modèle | Partie 10 |
| `app/main.py` | L'en-tête `X-Modele` | Partie 10 |
| `app/static/index.html` | Le style, le message d'accueil, le titre `Assistant de PRÉNOM`, le modèle sous chaque réponse | Parties 8 et 10 |
| `tests/test_api.py` | Le test du titre, mis à jour | Partie 8 |
| `app/connaissances.md` | Le paragraphe « Événements » | Étape 5 |
| `RENDU.md` | Vos captures et réponses | Tout au long |
| `rendu/` | Le notebook Colab exécuté | Bonus B seulement |

Les autres fichiers sont identiques à ceux du dépôt du cours. Sur l'instance, `docker compose exec ollama ollama list` affiche notamment `eps-assistant:v1`, votre v2, `eps-assistant` (étape 4), `bge-m3` (étape 5) et `llama3.2:3b`.

### Changer de compte Learner Lab en cours d'évaluation

Tout ce qui est sur AWS reste dans l'ancien compte : l'instance, ses modèles, le dépôt d'images, le registre S3. On ne peut pas les transférer : le Learner Lab interdit de partager une image d'instance avec un autre compte. En revanche, tout se reconstruit, parce que votre dépôt GitHub et les modèles sur Google Drive ne dépendent d'aucun compte AWS.

Dans le nouveau compte, avec votre dépôt actuel (ne le recréez pas) :

1. **Étape 1** : tâches 1.1, 1.2 et 1.4 seulement. Sautez la tâche 1.3.
2. **Étape 2** : tâche 0 (ECR), puis tâches 1 et 2 (la pile), avec l'adresse de votre dépôt actuel.
3. **Étape 3** : sur GitHub, **Settings** > **Actions** > **Runners**, supprimez l'ancien exécuteur (**Remove runner** > **Force remove**), puis refaites la tâche 1 pour en installer un sur la nouvelle instance.
4. **Étape 5** : tâches 2 et 3 (`bge-m3`, puis `RAG=1` dans `.env`).
5. **Partie 1** : recréez le registre. Son nom contient le numéro du nouveau compte.
6. **Partie 2** : republiez v1 depuis Google Drive.
7. **v2** : pour la voie B, refaites la voie B de la partie 6. Pour la voie A, faites de même avec votre copie sur Google Drive (étape 9 du notebook) : partagez-la (**Tous les utilisateurs disposant du lien**), et utilisez son identifiant et votre `NOM` dans les commandes de la voie B.
8. **Dans le dépôt**, remplacez l'ancien numéro de compte par le nouveau dans la ligne `MODEL_S3` de `deploy/modele.env`, et de `deploy/v1.env` et `deploy/v2.env` s'ils existent. Faites **Commit changes** : le pipeline télécharge les modèles depuis le nouveau registre et redéploie l'application.

Pour le bonus B, gardez le notebook exécuté du premier entraînement : il fait foi. L'empreinte de votre v2 ne change pas, puisque c'est le même fichier.

### Si ça bloque

| Symptôme | Remède |
| --- | --- |
| Étape 1.2 : `DELETE_FAILED`, ou la commande ne rend pas la main après 10 minutes | Console **CloudFormation** > pile `llm-lab` > **Delete**, puis relancez le bloc |
| Étape 1.3 : le nom `llm-lab` est déjà pris sur votre compte GitHub | Renommez l'ancien dépôt (**Settings** > **Repository name**, par exemple `llm-lab-ancien`), ou choisissez un autre nom et utilisez-le partout à la place de `llm-lab` |
| Voie B : le fichier téléchargé fait quelques Ko | Le lien Drive de l'enseignant n'est pas encore partagé, ou Google limite les téléchargements : prévenez l'enseignant |
| `create-bucket` : `AccessDenied` | Le Learner Lab refuse la création : prévenez l'enseignant |
| `create-bucket` : `BucketAlreadyExists` | Le nom est pris : ajoutez un suffixe, par exemple `llm-lab-modeles-COMPTE-2`, et gardez-le partout |
| CloudShell : `No module named 'boto3'` | `pip3 install --user boto3`, puis relancez la commande |
| Colab : `Échec de l'envoi`, avec `AccessDenied` ou `Request has expired` | L'URL a expiré (une heure) ou a été mal copiée : régénérez-la dans CloudShell |
| « Déployer le modèle » : `fatal error: An error occurred (404)` ou `(403)` | Le chemin `MODEL_S3` est faux, ou le fichier n'est pas dans le registre : comparez avec `aws s3 ls` |
| « Déployer le modèle » : `FAILED` et « Empreinte différente » | `MODEL_SHA256` ne correspond pas : recopiez exactement celle affichée par le notebook ou par `sha256sum` |
| « Déployer le modèle » : `deploy/modele.env: line 6: unexpected EOF while looking for matching` | Le guillemet fermant de `SYSTEM_PROMPT` manque : ajoutez `"` à la fin de la dernière ligne |
| « Déployer le modèle » : `no such file or directory: deploy/modele.env` | Le fichier n'est pas à cet emplacement exact : vérifiez le nom du dossier `deploy` |
| Dernière étape : « Le service ne répond pas avec la version et le modèle attendus » | Lisez le JSON affiché : si `modele_pret` vaut `false`, le modèle n'existe pas dans Ollama (`docker compose exec ollama ollama list` sur l'instance) |
| `No space left on device` | Chaque version occupe 2 Go : supprimez les anciennes avec `docker compose exec ollama ollama rm NOM:VERSION`, et les vieilles images avec `docker image prune -af` |
| Interface inchangée après une modification de style | Le pipeline n'a pas fini, ou le navigateur garde l'ancienne page : **Ctrl + F5** |

### Nettoyage, à la fin du cours

Le registre coûte quelques centimes par mois. Pour le supprimer, avec toutes ses versions, dans CloudShell :

```bash
python3 - llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text) <<'FIN'
import sys, boto3
registre = boto3.resource("s3").Bucket(sys.argv[1])
registre.object_versions.delete()
registre.delete()
print("Registre supprimé")
FIN
```

Un bucket versionné ne peut pas être supprimé par `aws s3 rb --force` : les anciennes versions l'en empêchent.
