# Lecture Rapide

**Lis n'importe quel texte de ton Mac mot par mot, à la vitesse que tu choisis, depuis le clic droit.**

> 🍎 **Mac uniquement** (macOS 13 Ventura ou plus récent, Intel ou Apple Silicon) · Gratuit · Open source · 100 % local
>
> 👉 **[Installer en 1 minute](#installation)** · 🇬🇧 [English below](#english)

Sélectionne un passage dans Aperçu, Acrobat, Safari, Mail, Word… puis clic droit › **Lecture Rapide**.
Le texte s'affiche un mot à la fois, centré sur une lettre de fixation colorée (méthode RSVP), ce qui évite
au regard de balayer les lignes et permet de lire beaucoup plus vite.

Pensé pour les **articles scientifiques en PDF** : avant la lecture, le texte est nettoyé de tout ce qui casse le fil.

- numéros de page, en-têtes et pieds de page qui reviennent à chaque page ;
- appels de citation : `[12]`, `[3–5]`, `(Dupont et al., 2021; Martin 2019)`, `Smith (2020)` ;
- appels de note (exposants `¹²`, chiffres collés après un mot ou un point) ;
- lignes d'éditeur : DOI, copyright, « Downloaded from… », dates de réception, e-mails d'auteurs ;
- la bibliographie en fin d'article ;
- les **notes de bas de page** et les appels de note en exposant ;
- les mots coupés en fin de ligne (`recher-` / `che` → `recherche`) et les lignes cassées par la mise en page.

Gratuit, libre (licence MIT), 100 % local : aucun texte ne quitte ton ordinateur.

## Raccourcis pendant la lecture

| Touche | Action |
|---|---|
| Espace | Lecture / pause |
| ↑ / ↓ | Plus vite / moins vite (±25 mots/min) |
| ← / → | Mot précédent / suivant |
| ⌥← / ⌥→ | Phrase précédente / suivante |
| O | Aperçu : tout le texte, mot en cours surligné (clic sur un mot pour y aller) |
| C | Basculer texte nettoyé / texte brut |
| R | Revenir au début |
| Échap | Quitter la lecture |

Réglages (icône du lièvre dans la barre de menus) : couleur de la lettre centrale, taille du texte, vitesse,
thème clair ou sombre, démarrage automatique, nettoyage activé ou non. Ils sont mémorisés.

Raccourci global : copie un texte puis **⌥⌘L**. Menu du lièvre › **Ouvrir un PDF…** pour lire un article entier.

### PDF ouverts dans Aperçu

Quand la sélection vient d'un PDF ouvert dans **Aperçu**, Lecture Rapide relit le PDF lui-même pour profiter
de sa mise en page : les en-têtes et pieds de page (haut et bas de page) et les notes de bas de page
(petite police sous le texte) sont reconnus par leur position et leur taille, et ne sont pas lus.
La première fois, macOS demande l'autorisation que Lecture Rapide « contrôle Aperçu » : clique **OK**.
(Si tu refuses, l'app nettoie quand même le texte copié, mais moins finement.
Tu peux changer d'avis dans Réglages Système › Confidentialité et sécurité › Automatisation.)

## Installation

### Méthode simple (1 minute, aucune connaissance technique)

1. Ouvre l'app **Terminal** : appuie sur `⌘ Espace`, tape `Terminal`, puis `Entrée`.
2. Copie la ligne ci-dessous, colle-la dans le Terminal (`⌘V`) et appuie sur `Entrée` :

   ```bash
   curl -fsSL https://raw.githubusercontent.com/AlexMarlet/lecture-rapide/main/scripts/install-release.sh | bash
   ```

3. C'est fini. Un petit lièvre 🐇 apparaît dans la barre de menus, en haut à droite de l'écran.

Pour essayer : ouvre un PDF, sélectionne un paragraphe, fais un **clic droit › Lecture Rapide**, puis appuie sur **Espace**.

> Cette commande télécharge la dernière version depuis ce dépôt et la copie dans ton dossier Applications.
> Tu peux lire exactement ce qu'elle fait dans [`scripts/install-release.sh`](scripts/install-release.sh).

### Sans Terminal

1. Télécharge `Lecture-Rapide.zip` depuis la page [Releases](https://github.com/AlexMarlet/lecture-rapide/releases/latest).
2. Double-clique pour le décompresser et glisse **Lecture Rapide.app** dans le dossier **Applications**.
3. Ouvre-la. Comme l'app n'est pas signée par un compte développeur Apple payant, macOS la bloque la première fois :
   va dans **Réglages Système › Confidentialité et sécurité**, descends jusqu'au message sur « Lecture Rapide »
   et clique **Ouvrir quand même**.

### Mettre à jour

Relance simplement la commande d'installation : elle remplace l'ancienne version.

### Désinstaller

Clique sur le lièvre dans la barre de menus › **Quitter**, puis mets **Lecture Rapide.app** (dans Applications) à la corbeille.

### Depuis les sources (développeurs)

```bash
git clone https://github.com/AlexMarlet/lecture-rapide.git
cd lecture-rapide
scripts/install.sh
```

(Nécessite les outils de développement Apple : `xcode-select --install`.)

## Le clic droit n'affiche pas « Lecture Rapide » ?

- Dans certaines apps, l'option est dans le sous-menu **Services** du clic droit.
- Vérifie qu'elle est cochée : **Réglages Système › Clavier › Raccourcis clavier… › Services › Texte › Lecture Rapide**.
- Lance l'app au moins une fois depuis le dossier Applications, puis redémarre l'app où tu lis (ou ta session).
- Tu peux toujours copier le texte et appuyer sur **⌥⌘L**.

## Développement

```bash
swift test                 # tests du nettoyage de texte et du rythme de lecture
scripts/build-app.sh       # construit build/Lecture Rapide.app
```

- `Sources/LectureRapideCore` : logique pure, testée (nettoyage du texte, découpage en mots, rythme).
- `Sources/LectureRapide` : l'app macOS (barre de menus, Service clic droit, fenêtre de lecture SwiftUI).

Chaque version taguée `v*` est construite et publiée automatiquement par GitHub Actions.

## Confidentialité

Aucune connexion internet, aucun compte, aucune statistique : le texte sélectionné est traité sur ton Mac et n'est envoyé nulle part.

## Contribuer

Une idée, un bug, un PDF mal nettoyé ? Ouvre une [issue](https://github.com/AlexMarlet/lecture-rapide/issues) (si possible avec un extrait du texte en question).

## Feuille de route

- [x] V1 Mac : clic droit partout, lecteur, nettoyage des PDF scientifiques
- [ ] Ouvrir directement un fichier PDF entier (détection des en-têtes par leur position sur la page)
- [ ] Mode liseuse (KOReader / Kobo / Kindle), à étudier

---

### English

**Lecture Rapide** is a free, open-source app for **macOS 13+** that adds a "Lecture Rapide" (speed reading) item to the
right-click menu of any app. It shows the selected text one word at a time (RSVP) with a colored fixation letter,
and cleans up scientific PDFs first (page numbers, running headers/footers, citation markers, footnote markers,
reference list, hyphenation). Keys: Space play/pause, ↑↓ speed, ←→ word, ⌥←→ sentence, O overview, C raw text, Esc quit.
Install with the one-liner above. MIT licensed.
