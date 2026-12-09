# Lecture Rapide

**Lis n'importe quel texte de ton Mac mot par mot, à la vitesse que tu choisis, depuis le clic droit.**

Sélectionne un passage dans Aperçu, Acrobat, Safari, Mail, Word… puis clic droit › **Lecture Rapide**.
Le texte s'affiche un mot à la fois, centré sur une lettre de fixation colorée (méthode RSVP), ce qui évite
au regard de balayer les lignes et permet de lire beaucoup plus vite.

Pensé pour les **articles scientifiques en PDF** : avant la lecture, le texte est nettoyé de tout ce qui casse le fil.

- numéros de page, en-têtes et pieds de page qui reviennent à chaque page ;
- appels de citation : `[12]`, `[3–5]`, `(Dupont et al., 2021; Martin 2019)`, `Smith (2020)` ;
- appels de note (exposants `¹²`, chiffres collés après un mot ou un point) ;
- lignes d'éditeur : DOI, copyright, « Downloaded from… », dates de réception, e-mails d'auteurs ;
- la bibliographie en fin d'article ;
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

Raccourci global : copie un texte puis **⌥⌘L**.

## Installation

Nécessite macOS 13 (Ventura) ou plus récent, Mac Intel ou Apple Silicon.

### En une ligne (recommandé)

Ouvre le Terminal et colle :

```bash
curl -fsSL https://raw.githubusercontent.com/AlexMarlet/lecture-rapide/main/scripts/install-release.sh | bash
```

### À la main

1. Télécharge `Lecture-Rapide.zip` depuis la page [Releases](https://github.com/AlexMarlet/lecture-rapide/releases/latest).
2. Décompresse-le et glisse **Lecture Rapide.app** dans le dossier **Applications**.
3. Premier lancement : l'app n'est pas signée par un compte développeur Apple, macOS la bloque donc une fois.
   Ouvre **Réglages Système › Confidentialité et sécurité**, descends jusqu'au message sur « Lecture Rapide »
   et clique **Ouvrir quand même**.

### Depuis les sources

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

## Feuille de route

- [x] V1 Mac : clic droit partout, lecteur, nettoyage des PDF scientifiques
- [ ] Ouvrir directement un fichier PDF entier (détection des en-têtes par leur position sur la page)
- [ ] Mode liseuse (KOReader / Kobo / Kindle), à étudier

---

### English

**Lecture Rapide** is a free, open-source macOS app that adds a "Lecture Rapide" (speed reading) item to the
right-click menu of any app. It shows the selected text one word at a time (RSVP) with a colored fixation letter,
and cleans up scientific PDFs first (page numbers, running headers/footers, citation markers, footnote markers,
reference list, hyphenation). Keys: Space play/pause, ↑↓ speed, ←→ word, ⌥←→ sentence, O overview, C raw text, Esc quit.
Install with the one-liner above. MIT licensed.
