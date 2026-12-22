# VibeChill

Un monde animé japonais, infini et tranquille. Un petit garçon s'y promène. Pas de but, pas de score.

![Aperçu](docs/apercu.jpg)

## Jouer

Ouvre `build/VibeChill.app` (macOS 11 ou plus sur Apple Silicon).

| Touche | Effet |
| --- | --- |
| ZQSD / WASD | marcher |
| Maj | courir |
| Souris ou flèches | regarder |
| **E** | tout le reste |
| Espace | sauter |
| P | mode photo (E pour déclencher) |
| F | plein écran |
| Échap | carnet : code du monde, volume, durée d'une journée |

Le même code donne toujours le même monde. Chaque monde cache 4 secrets.

## Construire

Godot 4.8. Tout est fait par des scripts : modèles (`tools/blender`), musique et sons (`tools/audio`), monde (`src`).

```bash
godot --headless --path . --export-release macOS build/VibeChill.app
```

Vérifier : `tools/tour.sh a b`, puis `c d`, `e f`, `g` (visite automatique du jeu).
