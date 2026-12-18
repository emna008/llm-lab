#!/bin/bash

# Déploie le modèle décrit dans deploy/modele.env.
# Lancé par le pipeline depuis la racine du dépôt.

set -euo pipefail

source deploy/modele.env

LLM_DIR=${LLM_DIR:-/opt/llm}
DEPOT=$(pwd)

NOM="$MODEL_NOM:$MODEL_VERSION"
FICHIER="$LLM_DIR/.modele-en-cours.gguf"

trap 'rm -f "$FICHIER"' EXIT

# Commande Ollama exécutée dans le conteneur
ollama() {
    (cd "$LLM_DIR" && docker compose exec -T ollama ollama "$@")
}

echo "== Modèle demandé : $NOM"

# Vérifier si le modèle existe déjà
if ollama list | grep -q "^${NOM}[[:space:]]"; then

    echo "Déjà présent dans Ollama : rien à télécharger"

else

    echo "== 1/3 Téléchargement depuis le registre : $MODEL_S3"

    aws s3 cp "$MODEL_S3" "$FICHIER" --no-progress

    echo "== 2/3 Vérification de l'empreinte SHA-256"

    if ! echo "$MODEL_SHA256  $FICHIER" | sha256sum -c -; then

        rm -f "$FICHIER"

        echo "Empreinte différente : fichier corrompu ou MODEL_SHA256 faux."
        echo "Déploiement annulé."

        exit 1
    fi

    echo "== 3/3 Création dans Ollama"

    (
        cd "$LLM_DIR"

        docker compose cp "$FICHIER" ollama:/tmp/modele.gguf

        docker compose cp \
            "$DEPOT/finetune/creer_modele.sh" \
            ollama:/tmp/creer_modele.sh

        docker compose exec -T ollama \
            sh /tmp/creer_modele.sh /tmp/modele.gguf "$NOM"
    )

    rm -f "$FICHIER"

fi

echo "== Bascule de l'application sur $NOM"

case "$SYSTEM_PROMPT" in
    *'"'*)
        echo "SYSTEM_PROMPT ne doit pas contenir de guillemet double"
        exit 1
        ;;
esac

# Mettre à jour le modèle dans .env
if grep -q '^MODEL=' "$LLM_DIR/.env"; then
    sed -i "s|^MODEL=.*|MODEL=$NOM|" "$LLM_DIR/.env"
else
    printf 'MODEL=%s\n' "$NOM" >> "$LLM_DIR/.env"
fi

# Mettre à jour le prompt système
sed -i '/^SYSTEM_PROMPT=/d' "$LLM_DIR/.env"

printf 'SYSTEM_PROMPT="%s"\n' "$SYSTEM_PROMPT" >> "$LLM_DIR/.env"

echo "Fichier .env mis à jour."
echo "Le pipeline va redémarrer l'application."
