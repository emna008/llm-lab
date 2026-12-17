# Évaluation 1 — Registre de modèles et déploiement par le pipeline

[Sommaire](README.md) · [← Étape 5 — Lab 7 : la recherche documentaire (RAG)](etape-5-lab7-rag.md) · [Évaluation 2 — Une version v2, et le retour arrière →](evaluation-2-version-v2.md)

Parties 1 à 5. Vous créez un registre de modèles dans S3, vous y publiez la version v1, puis vous faites déployer ce modèle par le pipeline.

## Partie 1 — Créer le registre de modèles dans S3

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

## Partie 2 — Publier la version v1 dans le registre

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

## Partie 3 — Décrire le modèle dans le dépôt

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

## Partie 4 — Écrire le script de déploiement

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

## Partie 5 — Brancher le script dans le pipeline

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

---

[Sommaire](README.md) · [← Étape 5 — Lab 7 : la recherche documentaire (RAG)](etape-5-lab7-rag.md) · [Évaluation 2 — Une version v2, et le retour arrière →](evaluation-2-version-v2.md)
