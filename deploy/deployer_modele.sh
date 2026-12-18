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
