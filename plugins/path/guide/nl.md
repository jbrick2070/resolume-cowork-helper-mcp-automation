# 3Dster: korte handleiding

**Sleep er een 3D-model in en het speelt mee met je muziek.** Gratis, voor Resolume Avenue en Arena 7.4 of nieuwer op Windows. De namen van de knoppen zijn in elk land Engels; deze pagina legt uit wat ze doen.

## Installeren

1. Sluit Resolume.
2. Kopieer `3Dster.dll` en `3DsterFX.dll` naar `Documents\Resolume Avenue\Extra Effects`. Bij Arena heet de map `Resolume Arena`. Bestaat `Extra Effects` niet, maak de map dan aan.
3. Start Resolume. **3Dster** staat onder Sources, **3Dster FX** onder Effects.

## De eerste minuut

1. Sleep **3Dster** op een lege clip. Het draait vanzelf. Zet **Sound From** op **External** en het beweegt mee met je geluidsingang. Voor muziek die in een clip van Resolume speelt, laat je het op **Composition** staan.
2. Druk op **Next Scene**. Elk van de 76 scènes stelt uiterlijk, licht en beweging samen in.
3. Druk op **Next Model** voor een van de 38 modellen, of sleep je eigen 3D-bestand op **File**.
4. Druk op **Next Shader** voor een van de 163 bewegende beelden erachter. Met **No Model** in het menu Model zie je alleen de shader.
5. Kies het model **Robot** en de scène **Dance Floor**. Hij vindt de beat en danst.

## De knoppen

| knop | wat hij doet |
|---|---|
| **Drive** | duwt het model aan: met de hand, met een fader of met een band van het geluid |
| **Music**, **Listen To**, **Sound From** | hoe sterk het vanzelf het geluid volgt, waarnaar het luistert (lage, midden- of hoge tonen, of alles) en waar het geluid vandaan komt |
| **Auto** | gaat vanzelf verder door shaders, modellen of scènes als de muziek weer inzet |
| **Look**, **Skin** | het materiaal, van chroom en glas tot blauwdruk, met daarop een patroon uit de wetenschap |
| **Size**, **Spin** | hoe groot, en welke kant het op draait. In het midden staat Spin stil |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | halen de vorm uit elkaar en buigen hem |
| **Copies**, **Array**, **Echo** | tot 40 kopieën, hoe ze staan, en de beat die erdoorheen loopt |
| **Dance**, **Play**, **Smooth** | welke dans, hoe snel, en hoe soepel het beweegt |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | licht en kleur |
| **Floor**, **Mirror**, **Level** | een spiegelend podium, hoeveel van de shader het metaal toont, en hoe helder de shader is |

## Je eigen modellen

- `.glb` is de veiligste keuze: kleuren, beelden, botten en dansen komen mee.
- `.gltf`, `.fbx` en `.obj` brengen ook hun kleuren mee, als hun beelden ernaast staan. `.stl` is alleen de vorm.
- Zet tekst en curves om in een mesh voordat je exporteert, en verberg de studiovloer.
- Een materiaal met `screen` in de naam toont de clip of de shader.
- Kan een bestand niet worden gelezen, dan staat de reden naast **File**.

## Oudejaarsavond

De zes shaders van het pack **Countdown** tellen af naar middernacht op oudejaarsavond en wensen daarna een gelukkig nieuwjaar. Ze gebruiken de klok van je computer: controleer of die goed staat.

## Goed om te weten

- **Volgt het de muziek niet?** Kies in Resolume onder Preferences, Audio je apparaat bij **Audio Input Device** en de kanalen ervan bij **External Audio FFT Input**. Zet daarna **Sound From** op **External**, of draai **Music** open.
- **De eerste keer:** een shader die nog nooit op deze computer heeft gedraaid, kan even haperen. Druk vóór de show één keer door je scènes heen, daarna loopt het soepel.
- **3Dster FX** heeft beide bestanden in dezelfde map nodig.
- **Andere computer:** zet je modellen in een map met de naam `models` naast de twee pluginbestanden.
- **Verwijderen:** wis beide bestanden en de map `%LOCALAPPDATA%\3Dster`.
- **Flitsen:** 3Dster is gemaakt om onder drie flitsen per seconde op een kwart van het beeld te blijven. We controleren dat met een eigen meter, niet met een gecertificeerde.

## Kortom

3D-modellen + shaders die je muziek spelen. Sleep je eigen bestand erin of begin met de 38 modellen die erbij zitten. 163 shaders, 76 scènes, 11 looks, zes figuren die op de beat dansen. Gratis en open source.
