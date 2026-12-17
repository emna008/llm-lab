# Évaluation — Reconstruire l'assistant, puis déployer ses modèles par le pipeline

**Durée** : 9 à 10 heures, en quatre séances · **Noté sur 20**, plus 3 points de bonus, note plafonnée à 20

## Ce que vous allez faire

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

## Conventions

Chaque étape donne l'action exacte, puis *le résultat attendu en italique*. Remplacez :

- `COMPTE` par votre numéro de compte AWS à 12 chiffres ;
- `GITHUB` par votre nom de compte GitHub ;
- `MON-CODE` par le code d'accès que vous choisissez pour l'interface (6 caractères au moins, sans espace) ;
- `PRÉNOM` par votre prénom.

> **Connexion lente ?** Ce travail reste faisable : aucun gros fichier ne passe par votre connexion. Les modèles circulent entre Google, Hugging Face et AWS. Gardez l'onglet Colab ouvert pendant l'entraînement : en cas de coupure, le calcul continue et vous retrouvez vos variables en rouvrant l'onglet. Si un terminal CloudShell ou Session Manager se ferme, rouvrez-le et relancez la dernière commande.

## Organisation conseillée

Une session Learner Lab dure 4 heures. Tout est conservé d'une séance à l'autre (dépôt, registre S3, modèles sur l'instance) : en reprenant, faites **Start Lab**, redémarrez l'instance `llm-lab` dans la console EC2, et relevez sa nouvelle adresse.

| Séance | Contenu | Durée |
| --- | --- | --- |
| 1 | Étape 1 (repartir de zéro), étape 2 (Lab 4), étape 3 (Lab 5) | 2 h 45 |
| 2 | Étape 4 (Lab 6), étape 5 (Lab 7) | 2 h |
| 3 | Parties 1 à 7 | 3 h |
| 4 | Parties 8 et 9, bonus A et B | 2 h |

## Rendu

Créez à la racine de votre dépôt un fichier `RENDU.md`. Au fil du travail, ajoutez-y les captures et réponses demandées, signalées par **📸 Rendu**. Pour ajouter une capture dans l'éditeur web de GitHub, faites-la glisser dans le texte. À la fin, envoyez à l'enseignant l'adresse de votre dépôt.

## Barème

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

## Sommaire

**Partie obligatoire**

- [Étape 1 — Repartir de zéro](etape-1-repartir-de-zero.md)
- [Étape 2 — Lab 4 : tout recréer avec CloudFormation](etape-2-lab4-cloudformation.md)
- [Étape 3 — Lab 5 : le pipeline CI/CD](etape-3-lab5-pipeline.md)
- [Étape 4 — Lab 6 : spécialiser l'assistant](etape-4-lab6-modele-affine.md)
- [Étape 5 — Lab 7 : la recherche documentaire (RAG)](etape-5-lab7-rag.md)

**Évaluation**

- [Évaluation 1 — Registre de modèles et déploiement par le pipeline](evaluation-1-registre-et-pipeline.md)
- [Évaluation 2 — Une version v2, et le retour arrière](evaluation-2-version-v2.md)
- [Évaluation 3 — Interface et questions](evaluation-3-interface-et-questions.md)

**Bonus et fin**

- [Bonus](bonus.md)
- [État final, aide et nettoyage](etat-final-aide-nettoyage.md)

La fiche existe aussi [en un seul fichier](evaluation-complete.md), pour l'imprimer.

**[Commencer : Étape 1 — Repartir de zéro →](etape-1-repartir-de-zero.md)**
