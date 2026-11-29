# Atlantic V5 : interface « dock et fenêtres »

## But
Moderniser un menu vieux de deux ans, avec un effet « wow », en gardant la même direction artistique (thème clair, vert d'accent, logo) et sans rien casser. La maquette « dock + fenêtres » est validée sur le principe, à enrichir en effets et animations.

## Objectifs
- Un dock en bas de l'écran remplace la fenêtre principale pour la navigation.
- Des fenêtres modernisées, plusieurs ouvertes à la fois et déplaçables.
- Des animations soignées, toutes coupées par le réglage existant « Interface animations ».

## Hors périmètre
- Le comportement des modules, les fichiers de jeu, les autres thèmes (`old`, `rise`).
- Les overlays (TargetInfo, TextGUI), la fenêtre legit et les notifications gardent leur apparence.
- Pas de nouvelles images à héberger : on réutilise les icônes actuelles.

## À ne pas casser
- L'API utilisée par les jeux : `vape.Categories.*`, `CreateModule`, `CreateToggle`, etc.
- Les profils sauvegardés : positions, catégories ouvertes, modules actifs, raccourcis, réglages.
- La touche d'ouverture, la recherche, l'infobulle, l'échelle (`scale`), le mobile.
- La réorganisation et la réinitialisation des fenêtres (réglages GUI).

## Approches
| Approche | Compromis | Choix |
|---|---|---|
| 1. Nouveau composant `Dock` qui pilote les boutons existants ; la fenêtre principale reste en mémoire et devient le panneau « Réglages » | Sauvegardes et API intactes ; un peu de code de liaison | **Retenue** |
| 2. Réécrire `GUI.lua` en dock | Plus propre, mais `vape.Categories.Main` est utilisé ailleurs (recherche, réglages, couleurs) | Non |
| 3. Nouveau thème à côté de `new` | Aucun risque pour l'ancien, mais environ 8 000 lignes dupliquées | Non |

## Contenu du dock
Logo, Combat, Blatant, Render, Utility, World, Inventory, séparateur, Friends, Profiles, Targets, séparateur, Overlays, Recherche, Réglages, Discord.
- Icônes seules, le nom apparaît au survol et sous les catégories ouvertes.
- Catégorie ouverte : pastille verte et point indicateur.
- Les catégories ajoutées par un jeu apparaissent automatiquement.
- Écran étroit ou mobile : icônes plus petites, dock défilant horizontalement.

## Fenêtres
- En-tête avec icône, nom et compteur de modules actifs.
- Interrupteur visible sur chaque module, fond vert pâle quand il est actif.
- Les trois points ouvrent les options ; le clic droit continue de fonctionner.
- Listes Friends, Profiles et Targets au même style.

## Effets et animations
1. Ouverture du menu : le dock monte, les fenêtres arrivent en cascade.
2. Survol du dock : l'icône grossit et se soulève, ses voisines un peu.
3. Ouverture et fermeture d'une fenêtre : ressort depuis le bas.
4. Modules : apparition échelonnée à l'ouverture.
5. Activation : bille à ressort, onde de couleur depuis le clic, compteur qui rebondit.
6. Glisser une fenêtre : légère prise de hauteur.
7. Options d'un module : dépliage progressif.

## Contraintes techniques
- Sources dans `src/guis/new` ; `dist/` est reconstruit par GitHub Actions après chaque push.
- Le bundler assemble les bibliothèques par ordre alphabétique : ne jamais utiliser un `local` avant sa déclaration (cause du premier crash).
- Seuls les `GuiObject` ont `Visible` (cause du second crash).
- `tween.lua` ne mémorise pas les animations en cours (`tween:Cancel` est sans effet) : à corriger en premier.
- Ni Roblox Studio ni interpréteur Luau disponibles : chaque étape est testée en jeu par l'auteur.

## Étapes (un test en jeu après chacune)
1. Corriger `tween.lua`.
2. Dock fonctionnel, fenêtre principale masquée. Le réglage « Réglages » ouvre le panneau actuel.
3. Nouveau style des fenêtres et des modules.
4. Effets et animations.
5. Finitions : mobile, réorganisation, couleurs personnalisées et arc-en-ciel.

Critère de réussite : aucune erreur dans la console F9, un ancien profil se recharge à l'identique, et chaque élément de l'ancienne fenêtre principale reste accessible.

## Laissé à l'implémentation
Dimensions exactes, durées et courbes d'animation, répartition du code entre les composants.
