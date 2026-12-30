# 3Dster : guide rapide

**Déposez n'importe quel modèle 3D : il joue avec votre musique.** Gratuit, pour Resolume Avenue et Arena 7.4 ou plus récent, sous Windows. Les noms des réglages sont en anglais dans tous les pays ; cette page explique ce qu'ils font.

## Installer

1. Fermez Resolume.
2. Copiez `3Dster.dll` et `3DsterFX.dll` dans `Documents\Resolume Avenue\Extra Effects`. Avec Arena, le dossier s'appelle `Resolume Arena`. Si `Extra Effects` n'existe pas, créez-le.
3. Lancez Resolume. **3Dster** se trouve sous Sources, **3Dster FX** sous Effects.

## La première minute

1. Faites glisser **3Dster** sur un clip vide. Il tourne tout seul. Réglez **Sound From** (dans le volet **Sound**) sur **External** et il bouge avec votre entrée audio. Pour une musique jouée dans un clip de Resolume, laissez **Composition**.
2. Appuyez sur **Next Scene**. Chacune des 76 scènes règle ensemble l'aspect, la lumière et le mouvement.
3. Appuyez sur **Next Model** pour l'un des 38 modèles, ou réglez Model sur **My File** et faites glisser votre propre fichier 3D sur **File**.
4. Appuyez sur **Next Shader** pour l'une des 163 images animées derrière lui. Avec **No Model** dans le menu Model, on voit le shader seul.
5. Choisissez le modèle **Robot** et la scène **Dance Floor**. Il trouve le rythme et danse.

## Les réglages

La plupart des réglages se trouvent dans des volets, comme **Sound** et **Look**. Cliquez sur un volet pour l'ouvrir.

| réglage | ce qu'il fait |
|---|---|
| **Drive** | pousse le modèle : à la main, avec un fader ou avec une bande du son |
| **Music**, **Listen To**, **Sound From** | à quel point il suit le son tout seul, ce qu'il écoute (basses, médiums, aigus ou tout) et d'où vient le son |
| **Auto** | passe tout seul aux shaders, modèles ou scènes suivants quand la musique reprend |
| **Random**, **Random Back** | un autre modèle, shader, look, une autre couleur et une autre forme d'une seule pression, et retour. Les interrupteurs du volet **Keep** gardent une partie telle quelle |
| **Look**, **Skin** | la matière, du chrome et du verre au plan technique, et par-dessus un motif venu des sciences |
| **Size**, **Spin** | la taille et le sens de rotation. Au milieu, Spin s'arrête |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | démontent et déforment l'objet |
| **Copies**, **Array**, **Echo** | jusqu'à 40 copies, leur disposition, et le rythme qui les traverse |
| **Object Turn**, **Object Spin**, **Copy Step** | tournent chaque copie sur son propre axe, la laissent tourner en continu, et tournent chaque copie un peu plus que la précédente |
| **Scene Turn**, **Scene Spin**, **Face Camera**, **Solo** | font le tour de toute la scène, gardent chaque copie face à vous, et montrent une seule copie, au premier plan |
| **Camera** | bouge toute seule avec la musique. **Orbit** se balance autour de la face avant, **Push In** se rapproche et arrive pile sur le temps, **Fly Past** passe tout près, **Cuts** saute à un nouvel angle sur le temps, et **Director** mélange le tout |
| **Text**, **Font**, **Depth** | des mots en volume : ce qu'ils disent, la police, et leur épaisseur |
| **Dance**, **Play**, **Smooth** | quelle danse, à quelle vitesse, et avec quelle douceur |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | lumière et couleur |
| **Floor**, **Mirror**, **Level** | une scène polie, ce que le métal reflète du shader, et la luminosité du shader |

## Vos propres modèles

- `.glb` est le choix le plus sûr : couleurs, images, squelette et jusqu'à huit danses sont inclus, mais pas les clés de forme (morph targets).
- `.gltf`, `.fbx` et `.obj` gardent aussi leurs couleurs si leurs images se trouvent à côté. `.stl` ne contient que la forme.
- Convertissez les textes et les courbes en maillage avant l'export, et masquez le sol du studio.
- Un matériau dont le nom contient `screen` montre le clip ou le shader.
- Si un fichier ne peut pas être lu, la raison s'affiche à côté de **File**.

## Mots et formes

- Choisissez **Your Words** dans le menu Model et écrivez dans **Text**. `|` commence une nouvelle ligne. **Font** prend le nom d'une police de votre ordinateur.
- **Shader Letters** montre les mêmes mots, remplis par le shader, ou par le clip dans **3Dster FX**.
- Une étoile, un cœur, un anneau, un éclair, un bloc, une flèche et un hexagone se trouvent à la fin du menu.
- Avec Model sur **My File**, un dessin `.svg` déposé sur **File** devient une forme en volume. Convertissez d'abord son texte en tracés et dissociez ses clones (`<use>`).

## Le réveillon

Les six shaders du pack **Countdown** comptent jusqu'à minuit le 31 décembre, puis souhaitent la bonne année. Ils utilisent l'horloge de votre ordinateur : vérifiez qu'elle est à l'heure.

## Bon à savoir

- **Il ne suit pas la musique ?** Dans Resolume, sous Preferences, Audio, choisissez votre appareil dans **Audio Input Device** et ses canaux dans **External Audio FFT Input**. Réglez ensuite **Sound From** sur **External**, ou montez **Music**.
- **La première fois :** un shader qui n'a jamais tourné sur cet ordinateur peut accrocher un instant. Passez une fois vos scènes en revue avant le spectacle, et tout reste fluide ensuite.
- **3Dster FX** a besoin des deux fichiers dans le même dossier.
- **Autre ordinateur :** mettez vos modèles dans un dossier nommé `models` à côté des deux fichiers du plugin.
- **Mises à jour :** une fois par jour, 3Dster demande à GitHub s'il existe une version plus récente. Il n'envoie que son numéro de version. Comme pour toute page web, GitHub voit aussi votre adresse internet. Rien n'est téléchargé tout seul. Pour l'arrêter, ouvrez le volet qui porte le numéro de version, sous **Drive**, et appuyez sur **Check: On**.
- **Désinstaller :** supprimez les deux fichiers et le dossier `%LOCALAPPDATA%\3Dster`.
- **Flashs :** 3Dster est conçu pour au plus trois grands flashs (plus d'un quart de l'image) par seconde. Nous le vérifions avec notre propre outil de mesure, qui n'est pas certifié. Regardez votre propre spectacle avant de le montrer à un public.

## En bref

Des modèles 3D + des shaders qui jouent votre musique. Déposez votre propre fichier ou commencez avec les 38 modèles inclus. 163 shaders, 76 scènes, 11 aspects, six personnages qui dansent en rythme. Gratuit et open source.
