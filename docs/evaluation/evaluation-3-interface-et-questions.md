# Évaluation 3 — Interface et questions

[Sommaire](README.md) · [← Évaluation 2 — Une version v2, et le retour arrière](evaluation-2-version-v2.md) · [Bonus →](bonus.md)

Parties 8 et 9.

## Partie 8 — Personnaliser l'interface

Toutes les modifications se font dans `app/static/index.html`, sur GitHub (crayon **Edit**). Regroupez-les si vous voulez : chaque **Commit changes** redéploie l'application. Après chaque déploiement, rechargez la page avec **Ctrl + F5**.

**Ne modifiez pas** les identifiants `id="…"` (`fil`, `saisie`, `question`, `envoyer`, `code`, `etat`) : le code JavaScript en a besoin.

### 8.1 — La couleur principale

Dans `<style>`, la première ligne définit des **variables CSS**. `--accent` colore vos messages et le bouton. Remplacez `--accent: #2563eb;` par une couleur de votre choix, par exemple `#0f766e` (vert canard), `#7c3aed` (violet), `#b91c1c` (rouge) ou `#ea580c` (orange).

*Attendu : vos messages et le bouton « Envoyer » prennent la nouvelle couleur.*

### 8.2 — Un bandeau coloré avec un sous-titre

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

### 8.3 — Des bulles de discussion

Remplacez les trois lignes `.msg`, `.user` et `.assistant` par :

```css
  .msg { padding: 10px 14px; border-radius: 18px; margin: 8px 0; white-space: pre-wrap; overflow-wrap: anywhere; box-shadow: 0 1px 3px #0002; }
  .user { background: var(--accent); color: #fff; margin-left: 15%; border-bottom-right-radius: 4px; }
  .assistant { border: 1px solid var(--bord); margin-right: 15%; background: #8881; border-bottom-left-radius: 4px; }
```

*Attendu : des bulles plus arrondies, ombrées, avec un coin pointu du côté de leur auteur.*

### 8.4 — Un message d'accueil

Tout en bas du fichier, juste avant la ligne `etat(); setInterval(etat, 15000);`, ajoutez :

```js
bulle('assistant', "Bonjour ! Je réponds à vos questions sur l'école. Saisissez votre code d'accès en haut à droite, puis posez votre question.");
```

Adaptez le texte à votre assistant. *Attendu : ce message s'affiche à l'ouverture de la page. Il n'est pas envoyé au modèle.*

### 8.5 — Le titre de l'onglet, et un test qui casse

1. Remplacez le texte entre `<title>` et `</title>` par `Assistant de PRÉNOM`, puis **Commit changes**.
2. Onglet **Actions**. *Attendu : le job `test` échoue sur `test_page_accueil`, et `deploy` est ignoré : le test vérifiait que la page contient « LLM Lab ».*
3. Corrigez le test : dans `tests/test_api.py`, remplacez `"LLM Lab" in r.text` par `"Assistant de" in r.text`, puis **Commit changes**. *Attendu : le pipeline repasse au vert et déploie votre nouveau titre.*

Un changement voulu de l'application doit s'accompagner de la mise à jour des tests qui le concernent : c'est le rôle de l'intégration continue de vous le rappeler.

### 8.6 — Une modification de votre choix

Faites au moins une modification personnelle. Quelques pistes :

- **la police** : dans `body { … }`, remplacez `system-ui, sans-serif` par `Georgia, serif` ou `"Trebuchet MS", sans-serif` ;
- **le fond** : ajoutez `background: #f8fafc;` dans `body { … }`, et vérifiez le résultat en mode sombre ;
- **le mode sombre** : ajoutez, à la fin du `<style>`, `@media (prefers-color-scheme: dark) { :root { --accent: #14b8a6; } }` ;
- **la largeur** : changez `max-width: 800px` dans `main` et `form` ;
- **un pied de page** : ajoutez une ligne sous le formulaire, avec votre nom et celui de votre assistant.

**📸 Rendu** : une capture de l'interface avant la partie 8 et une après, et le journal du test en échec de 8.5.

## Partie 9 — Questions de synthèse

Répondez dans `RENDU.md`, en quelques lignes chacune.

1. Pourquoi le fichier du modèle n'est-il pas dans le dépôt Git ? Qu'est-ce qui y est à la place ?
2. À quoi sert l'empreinte SHA-256 ? Que se passerait-il si quelqu'un remplaçait le fichier dans S3 sans changer `deploy/modele.env` ?
3. Pour envoyer un modèle depuis Colab, l'étape 10 du notebook fait générer une URL d'envoi dans CloudShell, plutôt que de coller des identifiants AWS dans Colab. Pourquoi ? Si vous avez suivi la voie B, lisez cette étape dans le notebook, sans l'exécuter.
4. Le chemin S3 contient déjà la version (`v1`, `v2`). À quoi sert alors le versionnage du bucket ?
5. Pourquoi le retour à v1 a-t-il été si rapide ? Que faudrait-il prévoir si l'on déployait 20 versions successives ?

---

[Sommaire](README.md) · [← Évaluation 2 — Une version v2, et le retour arrière](evaluation-2-version-v2.md) · [Bonus →](bonus.md)
