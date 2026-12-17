# Étape 1 — Repartir de zéro

[Sommaire](README.md) · [← Présentation](README.md) · [Étape 2 — Lab 4 : tout recréer avec CloudFormation →](etape-2-lab4-cloudformation.md)

**Durée** : 20 min · **Objectif** : effacer tout ce qui reste de vos essais précédents, pour que chaque commande de la suite donne exactement le résultat annoncé.

Si vous n'avez jamais rien fait dans votre Learner Lab, faites quand même cette étape : les commandes ne signalent aucune erreur quand il n'y a rien à effacer.

> **Vous faites l'évaluation sur un nouveau compte Learner Lab ?** C'est prévu : faites toute l'étape 1. Côté AWS, les commandes ne trouveront rien à effacer. Côté GitHub, repartez bien d'un dépôt neuf (1.3) : un ancien dépôt contient des chemins S3 avec le numéro de votre ancien compte, et son exécuteur pointe vers une instance qui n'existe pas dans le nouveau. Si vous changez de compte en cours d'évaluation, voyez la page « État final, aide et nettoyage ».

## 1.1 — Ouvrir la console AWS

1. Connectez-vous à AWS Academy et ouvrez le cours **AWS Academy Learner Lab**.
2. Cliquez **Modules**, puis **Launch AWS Academy Learner Lab**.
3. Cliquez **Start Lab**, en haut à droite. *Attendu : le point à côté de « AWS » passe du rouge au vert en 1 à 3 minutes.*
4. Cliquez sur **AWS**, à côté du point vert. *Attendu : la console AWS s'ouvre dans un nouvel onglet.*
5. En haut à droite de la console, vérifiez que la région est **United States (N. Virginia)**, c'est-à-dire `us-east-1`.
6. Cliquez l'icône **CloudShell** (un terminal, dans la barre du haut). *Attendu : un terminal s'ouvre en bas de page en moins d'une minute.*

## 1.2 — Effacer vos anciennes ressources AWS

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

## 1.3 — Repartir d'un dépôt GitHub neuf

1. Si vous avez déjà un dépôt `llm-lab` sur votre compte GitHub, renommez-le pour garder votre travail des labs : dépôt > **Settings** > **Repository name**, saisissez `llm-lab-ancien`, puis **Rename**. Son exécuteur et ses chemins S3 désignent votre ancien compte AWS : ce dépôt ne servira plus que de souvenir. Vous pouvez aussi le supprimer (**Settings** > tout en bas, **Delete this repository**).
2. Ouvrez le dépôt du cours, indiqué par l'enseignant, puis cliquez **Use this template** > **Create a new repository**.
3. Dans **Repository name**, saisissez `llm-lab`. Choisissez **Public**. Cliquez **Create repository**. *Attendu : votre dépôt `GITHUB/llm-lab` contient notamment les dossiers `app`, `finetune`, `infra`, `pipeline` et `tests`, et le fichier `app/connaissances.md`.*

Le dépôt doit être **public** : l'instance le clonera sans mot de passe à l'étape 2.

## 1.4 — Vérifier que tout est propre

Dans CloudShell :

```bash
aws sts get-caller-identity --query Account --output text
aws cloudformation describe-stacks --stack-name llm-lab --query "Stacks[0].StackStatus" --output text
aws ecr describe-repositories --query "repositories[].repositoryName" --output text
```

*Attendu : votre numéro de compte à 12 chiffres, notez-le ; puis `An error occurred (ValidationError) … Stack with id llm-lab does not exist` ; puis une ligne vide.*

**📸 Rendu** : la sortie de ces trois commandes.

---

[Sommaire](README.md) · [← Présentation](README.md) · [Étape 2 — Lab 4 : tout recréer avec CloudFormation →](etape-2-lab4-cloudformation.md)
