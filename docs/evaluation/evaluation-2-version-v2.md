# Évaluation 2 — Une version v2, et le retour arrière

[Sommaire](README.md) · [← Évaluation 1 — Registre de modèles et déploiement par le pipeline](evaluation-1-registre-et-pipeline.md) · [Évaluation 3 — Interface et questions →](evaluation-3-interface-et-questions.md)

Parties 6 et 7. Vous publiez un deuxième modèle, vous le déployez par un simple commit, puis vous revenez à l'ancien.

## Partie 6 — Publier une version v2 dans le registre

Il vous faut un deuxième modèle, différent de v1, pour la suite. Deux voies :

- **Voie A, votre propre assistant entraîné dans Colab** : elle demande un compte Google et la carte graphique gratuite de Colab, et elle seule donne droit au **bonus B** ;
- **Voie B, le modèle Colab de l'enseignant** : sans Colab ni compte Google, tout se fait sur votre instance. Elle permet d'obtenir toutes les notes de l'évaluation, y compris le bonus A ; seul le bonus B lui est fermé.

### Voie A — Votre propre assistant, entraîné dans Colab

1. Choisissez un sujet qui vous est propre : un club, une association, un métier, un lieu, un loisir. Les informations doivent être exactes et publiques.
2. Ouvrez le notebook Colab depuis le bouton « Open in Colab » de la page d'accueil du dépôt du cours.
3. Suivez les étapes 0 à 6, avec :
   - `SOURCE = "perso"` et un `NOM_MODELE` à vous, par exemple `assistant-robotique` (minuscules, sans espace ni accent) ;
   - **au moins 20 faits** dans `MES_FAITS`, avec leurs 4 formulations et leur question de test, et au moins 3 refus dans `MES_REFUS`.
4. Faites l'étape 7 (fusion, conversion, compression). L'étape 8 est facultative. Faites aussi l'étape 9 (copie dans votre Google Drive) : c'est votre sauvegarde. Votre registre S3 reste dans le compte Learner Lab où vous l'avez créé, et si vous deviez changer de compte, c'est cette copie qui vous éviterait de réentraîner le modèle.
5. Faites l'**étape 10** du notebook, « Publier le modèle dans votre registre S3 », avec la version `v2`. Elle vous fait générer une URL d'envoi dans CloudShell, puis affiche le contenu de `deploy/modele.env` pour votre modèle : copiez-le en entier, jusqu'au guillemet `"` final.
6. **Ne fermez pas Colab tout de suite** : pour le bonus B, téléchargez d'abord le notebook exécuté (**Fichier** > **Télécharger** > **Télécharger le fichier .ipynb**).

*Attendu à l'étape 10 : `Envoi en cours…`, puis `Envoi : 1.9 Go en … s vers s3://llm-lab-modeles-COMPTE/NOM/v2/model.gguf`.*

### Voie B — Le modèle Colab de l'enseignant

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

### Pour les deux voies

Dans CloudShell, vérifiez que le registre contient vos deux versions :

```bash
aws s3 ls --recursive --human-readable s3://llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text)/
```

*Attendu : deux lignes de 1.9 GiB, `eps-assistant/v1/model.gguf` et `NOM/v2/model.gguf` (ou `mon-assistant/v2/model.gguf` pour la voie B).*

**📸 Rendu** : la voie choisie, et la sortie de `aws s3 ls`.

## Partie 7 — Déployer v2 par un commit, puis revenir en arrière

1. GitHub > `deploy/modele.env` > **Edit**. Remplacez tout le contenu par le bloc de la partie 6 : celui affiché par l'étape 10 du notebook (voie A), ou celui donné dans la fiche (voie B). Puis **Commit changes**. Vérifiez que la dernière ligne se termine bien par un guillemet `"` : il manque souvent à la copie.
2. Onglet **Actions**. *Attendu, après 3 minutes environ : l'étape « Déployer le modèle » télécharge, vérifie (`OK`) et crée `NOM:v2` ; la dernière étape affiche `modèle NOM:v2 en service`.*
3. Rechargez l'interface et posez des questions : sur votre sujet pour la voie A, sur l'école pour la voie B. *Attendu : l'en-tête affiche « NOM:v2 » (voie A) ou « mon-assistant:v2 » (voie B).*
4. **Retour arrière** : onglet **Actions** > l'exécution du commit de la partie 5 > **Re-run all jobs**. *Attendu : l'étape « Déployer le modèle » affiche `Déjà présent dans Ollama : rien à télécharger`, et l'interface revient à « eps-assistant:v1 » en moins d'une minute.*
5. Relancez de la même façon l'exécution la plus récente pour revenir à v2.

**📸 Rendu** : les deux journaux de « Déployer le modèle » (premier déploiement de v2, puis retour à v1 sans téléchargement), et l'interface avec votre v2.

---

[Sommaire](README.md) · [← Évaluation 1 — Registre de modèles et déploiement par le pipeline](evaluation-1-registre-et-pipeline.md) · [Évaluation 3 — Interface et questions →](evaluation-3-interface-et-questions.md)
