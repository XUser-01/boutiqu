# 🛍️ Ma boutique — bijoux, accessoires, soins & box cadeaux

Une mini-boutique pensée pour le téléphone et les connexions lentes :

- **la vitrine** (`index.html`) : tes clientes parcourent tes articles par catégorie (bracelets, bagues, colliers, soins…), ouvrent la fiche d'un article, et te commandent **sur WhatsApp** en un clic ;
- **l'espace privé** (`admin.html`) : toi seule gères les articles, le stock, les prix, les coûts, les marges, et tu suis tes **ventes** (statistiques) ;
- **gratuit** pour démarrer, **aucun code à écrire**.

Prévois environ **45 minutes**. Tu as besoin d'un ordinateur (ou d'un téléphone avec un grand écran), d'une adresse email, et du numéro WhatsApp de la boutique.

> **Petit lexique** (les mots que tu vas rencontrer)
> - **Supabase** : un service en ligne qui garde tes données (articles, stock), tes photos, et ton mot de passe de connexion.
> - **GitHub** : un site qui range les fichiers du projet, comme un dossier partagé en ligne.
> - **Cloudflare Pages** : un service qui met ton site en ligne à partir des fichiers rangés sur GitHub.
> - **SQL** : le langage des bases de données. Tu n'as rien à apprendre : tu vas juste *copier-coller* un script déjà écrit.
> - **Clé « anon »** : une clé *publique* qui permet au site de parler à Supabase. Elle n'est pas secrète (elle est faite pour être visible). Ce qui protège tes données, ce sont les règles du script SQL.
> - **Clé « service_role » / « secret »** : au contraire, une clé *très secrète* qui donne tous les droits. **Ne la copie jamais dans le site.**

---

## Étape 1 — Créer le projet Supabase

1. Va sur **supabase.com** → **Start your project** → crée un compte (avec GitHub ou ton email).
2. Clique sur **New project**.
3. Donne un nom (ex. `boutique`), choisis un **mot de passe de base de données** (note-le quelque part, tu n'en auras presque jamais besoin), et pour **Region** choisis la plus proche de chez toi (ex. *West EU – Paris* ou *Frankfurt*).
4. Clique **Create new project** et attends 1 à 2 minutes.

## Étape 2 — Désactiver les inscriptions (⚠️ très important)

Par défaut, n'importe qui pourrait créer un compte sur ta boutique. On l'interdit :

1. Dans Supabase : **Authentication** → **Sign In / Providers** (selon la version : *Providers* ou *Settings*).
2. Dans **Email**, désactive **« Allow new users to sign up »** (autoriser les nouvelles inscriptions) → **Save**.

> Les noms des menus Supabase changent de temps en temps. Cherche le mot *sign up* / *inscription*.

## Étape 3 — Créer ton compte unique

1. **Authentication** → **Users** → **Add user** → **Create new user**.
2. Écris **ton email** et **un mot de passe solide**.
3. **Coche « Auto Confirm User »** (sinon la connexion sera refusée) → **Create user**.

C'est avec cet email et ce mot de passe que tu te connecteras à `admin.html`. Il n'y a qu'un seul compte.

## Étape 4 — Exécuter `schema.sql` (la base de données)

1. Dans Supabase : **SQL Editor** → **New query**.
2. Ouvre le fichier **`schema.sql`**, copie **tout** son contenu, colle-le dans l'éditeur.
3. Clique sur **Run**. Tu dois voir : **Success. No rows returned**.

Vérifie :
- **Table Editor** : tu vois `products`, `boxes`, `box_items`, `settings`, `sales` ;
- **Storage** : tu vois un dossier (« bucket ») **`photos`** marqué *Public*.

> Tu peux relancer le script sans danger : il ne supprime rien. **Si tu avais déjà une ancienne version de la boutique**, relance-le une fois : il ajoute les catégories, les descriptions et le journal des ventes sans toucher à tes articles.
> Supabase peut afficher un avertissement **« Security Definer View »** sur `public_products` et `public_boxes`. C'est **normal et voulu** : ces deux « vues » sont la seule porte ouverte au public, et elles ne montrent jamais tes coûts, ton stock ni tes frais.

## Étape 5 — Récupérer l'adresse et la clé publique

1. **Project Settings** (l'engrenage) → **API** (ou **API Keys**).
2. Copie **Project URL** (ex. `https://abcdefgh.supabase.co`).
3. Copie la clé **`anon` `public`** (ou **`publishable`** dans les projets récents).

⛔ Ne copie **pas** la clé `service_role` ou `secret`. (Si tu te trompes, le site refuse de démarrer et t'avertit.)

## Étape 6 — Renseigner le fichier `js/config.js`

Ouvre `js/config.js` (avec le Bloc-notes, ou directement sur GitHub à l'étape suivante) et remplace les deux valeurs :

```js
export const SUPABASE_URL = 'https://abcdefgh.supabase.co';
export const SUPABASE_ANON_KEY = 'eyJhbGciOi... (ta clé anon, très longue)';
```

Garde bien les guillemets `'...'` et le `;` à la fin.

*(Facultatif, plus tard)* : change les couleurs dans `css/base.css` (tout en haut, section « À PERSONNALISER »), et remplace `img/og.jpg` par ta propre image (1200 × 630 px) : c'est l'image qui s'affiche quand on partage ton lien sur WhatsApp.

## Étape 7 — Mettre les fichiers sur GitHub

1. Crée un compte sur **github.com**.
2. **+** (en haut à droite) → **New repository** → nom : `boutique` → **Private** est possible (Cloudflare sait le lire) → **Create repository**.
3. Clique sur **uploading an existing file**, puis **glisse le *contenu* du dossier** : `index.html`, `admin.html`, `manifest.json`, `_headers`, `schema.sql`, `README.md` et les dossiers `css`, `js`, `img`, `fonts`.
   ⚠️ `index.html` doit se trouver **à la racine** (pas dans un sous-dossier).
4. Clique **Commit changes**.

## Étape 8 — Mettre le site en ligne avec Cloudflare Pages

1. Crée un compte sur **dash.cloudflare.com**.
2. **Workers & Pages** → **Create** → onglet **Pages** → **Connect to Git** → autorise GitHub → choisis ton dépôt `boutique`.
3. Réglages de déploiement :
   - **Framework preset** : `None`
   - **Build command** : *(laisse vide)*
   - **Build output directory** : `/` (ou laisse vide)
4. **Save and Deploy**. Après une minute, tu obtiens une adresse du type **`https://boutique-xxx.pages.dev`**. C'est ta boutique ! 🎉

**Dernier réglage — l'aperçu WhatsApp** : sur GitHub, ouvre `index.html` → ✏️ (modifier) → remplace les deux `https://VOTRE-SITE.pages.dev` (lignes `og:url` et `og:image`) par ta vraie adresse → **Commit changes**. Cloudflare met le site à jour tout seul. (WhatsApp garde les aperçus en mémoire quelques jours.)

> Chaque modification d'un fichier sur GitHub redéploie automatiquement le site en ~1 minute.
> Si tu utilises un domaine personnalisé pour Supabase (rare), adapte aussi la ligne `Content-Security-Policy` du fichier `_headers`.

## Étape 9 — Premier tour

1. Ouvre `https://ton-site.pages.dev/admin.html` → connecte-toi (email + mot de passe de l'étape 3).
2. **Réglages** : nom de la boutique, phrase d'accueil, **numéro WhatsApp** avec l'indicatif du pays, **sans `+`** ni espaces (Burkina Faso : `226` + 8 chiffres → `22670123456`). Utilise « Tester le lien WhatsApp ».
3. **Articles** : « Ajouter un article » (nom, catégorie, couleur ou variante, description, coût d'achat, prix, stock, photo). La catégorie sert de filtre sur la vitrine : écris-en une nouvelle ou choisis dans la liste.
4. **Box** : compose une box en choisissant des articles ; le coût, le gain et la marge se calculent **en direct**.
5. Ouvre `https://ton-site.pages.dev` : ta vitrine est prête. Partage ce lien à tes clients !

## Étape 10 — Ajouter l'admin à l'écran d'accueil du téléphone

- **Android (Chrome)** : ouvre `admin.html` → menu **⋮** → **Installer l'application** (ou *Ajouter à l'écran d'accueil*).
- **iPhone (Safari uniquement)** : ouvre `admin.html` → bouton **Partager** (carré avec une flèche) → **Sur l'écran d'accueil** → **Ajouter**.

Tu ouvres alors ton espace comme une vraie application, et tu restes connectée.

---

## Au quotidien

| Je veux… | Je fais… |
|---|---|
| Noter une vente d'article | Onglet **Articles** → **Vendu** (le stock baisse et la vente est notée) |
| Réapprovisionner | **+1**, ou **Modifier** pour changer le stock d'un coup |
| Noter une vente de box | Onglet **Box** → choisis le nombre → **Box vendue ×n** (le stock des articles baisse tout seul ; s'il en manque un, rien ne change et on te dit lequel) |
| Cacher un article | **Modifier** → désactive **Visible sur la boutique** |
| Un article est épuisé | Rien à faire : à stock 0 il passe tout seul en **Épuisé** sur la vitrine (et une box aussi si un de ses articles manque) |
| Voir mes ventes | Onglet **Ventes** : chiffre d'affaires, bénéfice, articles qui partent vite, ruptures à prévoir, meilleurs jours et moments, export CSV |
| Corriger une vente notée par erreur | Onglet **Ventes** → **Dernières ventes** → **Annuler** (la vente disparaît et le stock revient) |

## Si ça ne marche pas

| Message | Cause probable |
|---|---|
| « L'adresse Supabase n'est pas renseignée » | `js/config.js` pas rempli ou pas enregistré sur GitHub (étape 6). |
| « Email ou mot de passe incorrect » | Mauvaise saisie, ou « Auto Confirm User » oublié à l'étape 3 (Supabase → Users → ouvre l'utilisateur et confirme-le). |
| « Ta session a expiré » | Reconnecte-toi. |
| La boutique reste vide / erreur après quelques jours | Un projet Supabase **gratuit** peut être mis **en pause** après une période d'inactivité : dans le tableau de bord Supabase, clique **Restore project**. |
| « Impossible de charger les outils » (admin) | Pas d'internet, ou le service jsDelivr est injoignable. Réessaie. |
| Les photos ne s'envoient pas | Vérifie que `schema.sql` a bien été exécuté jusqu'au bout (le dossier `photos` doit exister). |

## Sécurité en 5 lignes

- Le public ne peut **rien lire** dans tes tables : il passe uniquement par deux « vues » qui montrent nom, couleur, photo, prix et « épuisé ». **Jamais** coût, stock ni frais.
- Seul ton compte connecté peut modifier quoi que ce soit (règles « RLS » du script SQL).
- Le site ne contient **que** l'adresse du projet et la clé publique `anon`.
- **Garde les inscriptions désactivées** (étape 2). Pour changer ton mot de passe : Supabase → Authentication → Users → ton utilisateur.
- Pense à **exporter tes données** de temps en temps (Table Editor → bouton **Export** → CSV).

## Les fichiers

| Fichier | Rôle |
|---|---|
| `index.html`, `css/shop.css`, `js/shop.js` | La vitrine publique |
| `admin.html`, `css/admin.css`, `js/admin.js`, `js/views/*` | L'espace privé |
| `js/config.js` | **Seul fichier à remplir** (étape 6) |
| `css/base.css` | Couleurs et style général (variables en haut) |
| `schema.sql` | Base de données + sécurité + photos + journal des ventes |
| `manifest.json`, `img/` | Application installable, icônes, image d'aperçu |
| `_headers` | En-têtes de sécurité (lus par Cloudflare) |

## Notes pour un développeur

- Aucun framework ni build : HTML/CSS/JS (modules ES). `supabase-js` est chargé depuis jsDelivr (version figée `2.120.0`) **uniquement dans l'admin**. La vitrine n'en a pas besoin : un seul `fetch` vers la fonction SQL `public_shop()` (réglages + articles + box en JSON) → ≈ 38 Ko de HTML/CSS/JS au total, ≈ 15 Ko compressés.
- Écritures sensibles faites en SQL, atomiques : `adjust_stock`, `use_box` (verrouillage des lignes, tout-ou-rien), `save_box` (box + composition en une transaction). Contraintes `CHECK` : stock jamais négatif.
- Les vues publiques sont « security definer » (propriétaire = `postgres`) ; `anon` n'a aucun droit direct sur les tables et seulement `SELECT` sur les vues / `EXECUTE` sur `public_shop()`.
- Tout texte affiché passe par un gabarit maison (`html` dans `js/utils.js`) qui échappe par défaut : pas d'injection HTML possible.
- Effets (ondes, confettis, compteurs, cœurs) : `js/fx.js`, coupés si l'utilisateur active « réduire les animations ».
