# Boucherie Foraine

Course, carnage et barbe à papa dans une fête foraine maudite, puis dans une ville cyberpunk sous la pluie. Un jeu Windows à l'esprit de Carmageddon, avec son propre univers, en deux versions : **PC** et **PC VR**.

![Carnage devant les stands](captures/2_carnage.jpg)

Sang et violence de dessin animé à toutes les courses : jeu réservé aux adultes.

## Deux circuits

- **Fête foraine** : grande roue, chapiteau, stands à pulvériser et bouche de clown géante.
- **Néo-Boucherie** : ville sous la pluie, robot boucher qui abat son couperet sur la route, tube où l'on roule la tête en bas, canal d'acide à sauter, tram, geisha hologramme de 16 mètres.

Le choix se fait dans le menu, sur PC comme en VR.

| | |
|---|---|
| ![Carnage sous la pluie](captures/neo_5_carnage.jpg) | ![Le robot boucher vient de frapper](captures/neo_2_robot_boucher.jpg) |
| ![Dans le tube, la tête en bas](captures/neo_3_tube.jpg) | ![Le saut du canal d'acide](captures/neo_4_canal.jpg) |
| ![L'envol au bout du viaduc](captures/neo_6_viaduc.jpg) | ![Le départ](captures/neo_1_depart.jpg) |
| ![Le tube vu depuis un casque VR](captures/neo_7_vr_tube.jpg) | ![Le menu](captures/neo_8_menu.jpg) |

## Jouer

1. Télécharge le zip de la dernière version dans [Releases](../../releases/latest) et décompresse-le.
2. Lance `BoucherieForaine.exe` (écran) ou `BoucherieForaineVR.exe` (casque, avec SteamVR, Quest Link ou Virtual Desktop déjà ouvert). Garde les fichiers `.pck` à côté des `.exe`.

Il n'y a rien à installer. Il faut une carte graphique compatible Vulkan. Toutes les commandes sont dans [LISEZMOI.txt](LISEZMOI.txt).

## Championnat

Neuf courses en trois étapes, avec un boss à la fin de chacune. Détruire le boss suffit pour gagner son véhicule : le Bus de ramassage, l'Éboueur, puis le Dépanneur. Chaque course a son ambiance, de la purée de pois à la lune de sang, et la dernière se court au lever du jour. La course libre garde les deux circuits.

| | |
|---|---|
| ![Le Bus de ramassage charge](captures/champ_1_bus.jpg) | ![L'Éboueur et ses sacs piégés](captures/champ_2_eboueur.jpg) |
| ![Le câble du Dépanneur au lever du jour](captures/champ_3_depanneur.jpg) | ![La page du championnat](captures/champ_4_menu.jpg) |

## Le dernier qui roule gagne

Une seule règle : rester le dernier en état de rouler. Pas de tours, pas de chrono. Les adversaires te chassent et se battent aussi entre eux. Les piétons ne sont que des bonus : ils rapportent les crédits qui paient les réparations.

- **La casse** : la tôle se plie là où ça tape et reste pliée, les pièces pendent puis s'arrachent, les pneus éclatent, les roues partent, les épaves finissent parfois coupées en deux. Moteur, boîte, direction, freins, châssis et roues s'usent séparément et changent la conduite.
- **Les réparations** : on tient la touche en roulant, les crédits filent. En panne, il reste 9 secondes pour payer le dépanneur, qui double son prix à chaque fois.
- **Les évolutions** : une victoire ou trois adversaires détruits donnent une pièce à choisir parmi trois. Huit pièces à trois niveaux, visibles sur chacun des neuf véhicules et montées au garage.
- **La sauvegarde** : trois parties séparées, enregistrées automatiquement et partagées entre les versions PC et VR.

| | |
|---|---|
| ![Choc de plein fouet](captures/casse_1_choc.jpg) | ![Épave coupée en deux](captures/casse_2_coupee.jpg) |
| ![Choix d'une évolution](captures/casse_3_evolution.jpg) | ![Le garage](captures/casse_4_garage.jpg) |

## La fête foraine en images

| | |
|---|---|
| ![Grille de départ](captures/1_grille_de_depart.jpg) | ![Sous le chapiteau](captures/3_chapiteau.jpg) |
| ![Vue du conducteur](captures/4_vue_conducteur.jpg) | ![La bouche du clown](captures/5_bouche_du_clown.jpg) |
| ![Course en VR](captures/6_vr_course.jpg) | ![Menu en VR](captures/7_vr_menu.jpg) |

## Commandes principales

| Action | Clavier AZERTY | Manette | VR |
|---|---|---|---|
| Accélérer, freiner | Z, S ou flèches | RT, LT | gâchettes |
| Tourner | Q, D ou flèches | stick gauche | volant attrapé avec le grip, ou stick gauche |
| Frein à main | Espace | A | X |
| Nitro | Maj | B ou RB | A |
| Réparer (tenir) | Retour arrière ou E | Y | B |
| Klaxon, corne de brume | H | LB | clic stick gauche |
| Remettre en piste | R | Select | Y |

## Contenu du dépôt

- `jeu/` : le projet Godot 4.7.2 (GDScript, moteur physique Jolt, rendu Forward+, OpenXR).
- `outils/` : les scripts Python qui fabriquent les voitures, les passants, les décors, les textures, les sons et la musique.
- `captures/` : les images de cette page.

## Fabriquer les .exe

Sans rien installer, GitHub compile les deux .exe et publie le zip dans Releases :

```bash
gh workflow run compiler.yml -R janintibo-art/boucherie-foraine
```

Sur un ordinateur, avec Godot 4.7.2 et ses modèles d'export Windows :

```bash
godot --headless --path jeu --import
```

```bash
godot --headless --path jeu --export-release "PC" ../build/BoucherieForaine.exe
```

```bash
godot --headless --path jeu --export-release "PC VR" ../build/BoucherieForaineVR.exe
```

Le dossier `build` doit exister. Les scripts de `outils/` demandent Python avec `bpy` (Blender 5), `numpy`, `scipy`, `scikit-image` et `Pillow`, plus `ffmpeg` pour la musique. Ils ne sont utiles que pour refaire les modèles ou les sons, déjà présents dans `jeu/assets`.

## Mises à jour légères

Au démarrage, le jeu charge les fichiers `maj_*.pck` posés à côté du .exe. Une correction pèse ainsi quelques Ko au lieu de 150 Mo.

## Crédits

Modèles, textures, sons et musique sont originaux et fabriqués par les scripts de ce dépôt. Les polices Creepster, Rye, Audiowide et Barlow Condensed sont sous licence libre OFL. Ce jeu n'est lié ni à Carmageddon ni à ses éditeurs, et n'en reprend aucun fichier.
