# Bonus

[Sommaire](README.md) · [← Évaluation 3 — Interface et questions](evaluation-3-interface-et-questions.md) · [État final, aide et nettoyage →](etat-final-aide-nettoyage.md)

Deux bonus, cumulables : la partie 10 (bonus A, +1) et la preuve de votre fine-tuning (bonus B, +2). La note finale reste plafonnée à 20.

## Partie 10 (bonus A, +1) — Basculer en direct entre v1 et v2

**Pour ceux qui ont réussi les parties 5 et 7**, avec v1 et v2 déployées. Au lieu de passer par un commit et le pipeline, on bascule l'application d'un modèle à l'autre depuis l'instance, en quelques secondes, et on regarde l'interface changer sans la recharger.

### 10.1 — Afficher sous chaque réponse le modèle qui l'a écrite

1. GitHub > `app/main.py` > **Edit**. Tout en bas, remplacez `headers={"X-Sources": entete})` par :

```python
headers={"X-Sources": entete, "X-Modele": MODEL})
```

2. GitHub > `app/static/index.html` > **Edit**. Remplacez la ligne qui commence par ``m.textContent = `${s.toFixed(1)} s`` par :

```js
    m.textContent = `${s.toFixed(1)} s · ${(reponse.length / s).toFixed(0)} caractères/s · ${r.headers.get('x-modele') || ''}`;
```

3. **Commit changes** après chaque fichier, puis attendez le pipeline vert. *Attendu : sous chaque réponse, la ligne de mesure se termine par le nom du modèle, par exemple `· mon-assistant:v2`.*

### 10.2 — Deux profils de modèle

1. **Add file** > **Create new file** > `deploy/v1.env`. Collez le contenu de `deploy/modele.env` de la partie 3 (celui de `eps-assistant`, version `v1`).
2. **Add file** > **Create new file** > `deploy/v2.env`. Collez le contenu actuel de `deploy/modele.env` (votre v2).
3. **Commit changes**. Le pipeline ne lit que `deploy/modele.env` : rien ne change dans l'application.

### 10.3 — Le script accepte un profil

GitHub > `deploy/deployer_modele.sh` > **Edit**. Remplacez la ligne `source deploy/modele.env` par :

```bash
source "${1:-deploy/modele.env}"              # profil à déployer : deploy/modele.env par défaut
```

**Commit changes**. Sans argument, le script lit toujours `deploy/modele.env` : le pipeline fonctionne comme avant.

### 10.4 — Basculer en direct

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

### 10.5 — Bascule directe ou bascule par commit ?

Faites un commit quelconque, par exemple une phrase ajoutée à `RENDU.md`, sans toucher à `deploy/modele.env`, puis regardez le modèle en service après le pipeline.

**📸 Rendu** : deux réponses à la même question, l'une signée v1, l'autre signée v2, et votre réponse à ces questions : quel modèle était en service après ce dernier commit, et pourquoi ? Pourquoi préfère-t-on, en production, la bascule par commit à la bascule directe ?

## Bonus B — Prouver votre fine-tuning dans Colab (+2)

**Seulement pour la voie A de la partie 6.** Une capture d'écran seule ne prouve pas grand-chose. Le bonus repose sur une **chaîne de preuves qui se recoupent** : la même empreinte SHA-256 doit apparaître à trois endroits indépendants, et elle doit être différente de celles des modèles fournis par l'enseignant.

### B.1 — Déposer le notebook exécuté dans votre dépôt

1. Si ce n'est pas déjà fait, dans Colab : **Fichier** > **Télécharger** > **Télécharger le fichier .ipynb**. Le fichier contient toutes les sorties de vos cellules.
2. Sur GitHub : **Add file** > **Create new file**, nom `rendu/LISEZMOI.md`, contenu : `Notebook Colab exécuté, pour le bonus B.` Puis **Commit changes**. Cela crée le dossier `rendu`.
3. Ouvrez le dossier `rendu`, puis **Add file** > **Upload files**, déposez votre fichier `.ipynb`, et **Commit changes**.

Le notebook déposé doit montrer, dans ses sorties :

- `SOURCE = "perso"` et votre liste `MES_FAITS` ;
- les six lignes `époque`, avec une perte finale inférieure à 0,05 ;
- les rappels avant et après l'entraînement (étapes 4 et 6) ;
- la sortie de l'étape 10, avec l'emplacement S3 et la ligne `MODEL_SHA256=…`.

### B.2 — Compléter `RENDU.md`

Ajoutez une section « Bonus B » avec :

1. l'empreinte `MODEL_SHA256` de votre v2, recopiée en texte ;
2. une capture de cette commande, dans CloudShell, qui montre la date de dépôt de votre modèle dans S3 :

```bash
aws s3api list-object-versions --bucket llm-lab-modeles-$(aws sts get-caller-identity --query Account --output text) --prefix NOM/ --query "Versions[].[Key,LastModified,Size]" --output table
```

3. une capture de l'étape « Déployer le modèle » du pipeline de la partie 7, avec la ligne `/opt/llm/.modele-en-cours.gguf: OK` ;
4. une capture de l'interface qui répond à une question sur **votre** sujet, avec « NOM:v2 » dans l'en-tête.

### Ce que l'enseignant vérifie

| Vérification | Où |
| --- | --- |
| La même empreinte figure dans la sortie de l'étape 10 du notebook, dans `deploy/modele.env` (historique Git de la partie 7) et dans `RENDU.md` | Dossier `rendu/`, historique de `deploy/modele.env`, `RENDU.md` |
| Le pipeline a vérifié cette empreinte sur le fichier de **votre** registre (`: OK`) | Onglet **Actions**, exécution de la partie 7 |
| L'empreinte est différente de celles des modèles fournis : `08cf3dd1…` (v1) et `1c66c4ac…` (voie B) | `deploy/modele.env` |
| Les faits du notebook correspondent aux réponses de l'interface | Notebook et capture de l'interface |
| Les dates se suivent : entraînement, dépôt dans S3, commit de la partie 7 | Notebook, `list-object-versions`, historique Git |

---

[Sommaire](README.md) · [← Évaluation 3 — Interface et questions](evaluation-3-interface-et-questions.md) · [État final, aide et nettoyage →](etat-final-aide-nettoyage.md)
