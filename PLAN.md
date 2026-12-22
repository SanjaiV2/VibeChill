# VibeChill : le plan

> Un anime dans lequel tu peux te balader, sans but, juste pour la vibe.

Un petit garçon se promène dans un monde 3D infini, style Ghibli / lofi. Il observe, c'est tout.

## Les règles

- Pas de but, pas de score, pas d'ennemis, pas de tutoriel.
- Une seule touche pour interagir avec ce qu'on croise.
- Même seed = même monde. Le monde se charge par morceaux autour du joueur.
- 60 images par seconde sur Mac.
- Peu de personnages : un village doit rester calme.
- **Si ce n'est pas beau, on n'avance pas.**

## Les outils

| Outil | Rôle |
|---|---|
| Godot 4.8 (GDScript) | le moteur du jeu et l'export de l'app Mac |
| Blender (scripts Python) | les modèles 3D : garçon, habitants, maisons, arbres |

## La méthode

À chaque étape : lancer le jeu, prendre une capture, vérifier le rendu et la fluidité, corriger, puis commit.
Une case est cochée seulement quand elle a été vérifiée dans le jeu qui tourne.

## Les étapes

### 1. La première belle scène
- [x] Une colline couverte d'herbe qui bouge avec le vent
- [x] Ciel de coucher de soleil : dégradé, gros nuages peints, brouillard doux
- [x] Cel shading, contour léger, glow
- [x] Le petit garçon qui marche

### 2. Le monde infini
- [x] Morceaux générés à partir d'un seed, chargés autour du joueur
- [x] Rues pavées, maisons en bois, lanternes, rizières, collines, forêts
- [x] Rivières, mer, ponts, escaliers, torii

### 3. L'ambiance
- [ ] Cycle complet : lever, midi, coucher, nuit étoilée, fenêtres allumées
- [ ] Pluie, sol mouillé qui reflète, flaques, vent
- [ ] Musique lofi qui change selon l'heure, sons de la nature

### 4. Les petits plaisirs
- [ ] Distributeurs (canettes, thé chaud, objets bizarres)
- [ ] Flaques, chats, bancs, toits, lucioles, ricochets
- [ ] Mode photo

### 5. Les habitants
- [ ] Papis, mamies, agriculteurs, éleveurs, enfants, commerçants
- [ ] Animaux de la ferme
- [ ] Une routine selon l'heure, des gestes plutôt que des dialogues

### 6. L'app Mac
- [ ] Icône, sauvegarde, partage du seed
- [ ] `VibeChill.app` exportée, lancée et vérifiée
