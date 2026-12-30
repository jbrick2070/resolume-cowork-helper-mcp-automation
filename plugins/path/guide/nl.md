# 3Dster: korte handleiding

**Sleep er een 3D-model in en het speelt mee met je muziek.** Gratis, voor Resolume Avenue en Arena 7.4 of nieuwer op Windows. De namen van de knoppen zijn in elk land Engels; deze pagina legt uit wat ze doen.

## Installeren

1. Sluit Resolume.
2. Kopieer `3Dster.dll` en `3DsterFX.dll` naar `Documents\Resolume Avenue\Extra Effects`. Bij Arena heet de map `Resolume Arena`. Bestaat `Extra Effects` niet, maak de map dan aan.
3. Start Resolume. **3Dster** staat onder Sources, **3Dster FX** onder Effects.

## De eerste minuut

1. Sleep **3Dster** op een lege clip. Het draait vanzelf. Zet **Sound From** (in de groep **Sound**) op **External** en het beweegt mee met je geluidsingang. Voor muziek die in een clip van Resolume speelt, laat je het op **Composition** staan.
2. Druk op **Next Scene**. Elk van de 76 scènes stelt uiterlijk, licht en beweging samen in.
3. Druk op **Next Model** voor een van de 38 modellen, of zet Model op **My File** en sleep je eigen 3D-bestand op **File**.
4. Druk op **Next Shader** voor een van de 163 bewegende beelden erachter. Met **No Model** in het menu Model zie je alleen de shader.
5. Kies het model **Robot** en de scène **Dance Floor**. Hij vindt de beat en danst.

## De knoppen

De meeste knoppen zitten in uitklapbare groepen, zoals **Sound** en **Look**. Klik op een groep om die te openen.

| knop | wat hij doet |
|---|---|
| **Drive** | duwt het model aan: met de hand, met een fader of met een band van het geluid |
| **Music**, **Listen To**, **Sound From** | hoe sterk het vanzelf het geluid volgt, waarnaar het luistert (lage, midden- of hoge tonen, of alles) en waar het geluid vandaan komt |
| **Auto** | gaat vanzelf verder door shaders, modellen of scènes als de muziek weer inzet |
| **Random**, **Random Back** | met één druk een ander model, een andere shader, look, kleur en vorm, en weer terug. De schakelaars in de groep **Keep** houden een deel vast |
| **Look**, **Skin** | het materiaal, van chroom en glas tot blauwdruk, met daarop een patroon uit de wetenschap |
| **Size**, **Spin** | hoe groot, en welke kant het op draait. In het midden staat Spin stil |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | halen de vorm uit elkaar en buigen hem |
| **Copies**, **Array**, **Echo** | tot 40 kopieën, hoe ze staan, en de beat die erdoorheen loopt |
| **Object Turn**, **Object Spin**, **Copy Step** | draaien elke kopie om haar eigen as, laten haar doordraaien, en draaien elke kopie iets verder dan de vorige |
| **Scene Turn**, **Scene Spin**, **Face Camera**, **Solo** | gaan om de hele scène heen, houden elke kopie naar je toe gericht, en tonen één kopie alleen, vooraan |
| **Camera** | beweegt vanzelf mee met de muziek. **Orbit** zwaait om de voorkant heen, **Push In** komt dichterbij en is er precies op de beat, **Fly Past** gaat er vlak langs, **Cuts** springt op de beat naar een nieuwe hoek, en **Director** mengt alles |
| **Text**, **Font**, **Depth** | woorden als massief model: wat er staat, het lettertype, en hoe dik ze zijn |
| **Dance**, **Play**, **Smooth** | welke dans, hoe snel, en hoe soepel het beweegt |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | licht en kleur |
| **Floor**, **Mirror**, **Level** | een spiegelend podium, hoeveel van de shader het metaal toont, en hoe helder de shader is |

## Je eigen modellen

- `.glb` is de veiligste keuze: kleuren, beelden, botten en tot acht dansen komen mee, shape keys (morph targets) niet.
- `.gltf`, `.fbx` en `.obj` brengen ook hun kleuren mee, als hun beelden ernaast staan. `.stl` is alleen de vorm.
- Zet tekst en curves om in een mesh voordat je exporteert, en verberg de studiovloer.
- Een materiaal met `screen` in de naam toont de clip of de shader.
- Kan een bestand niet worden gelezen, dan staat de reden naast **File**.

## Woorden en vormen

- Kies **Your Words** in het menu Model en typ in **Text**. `|` begint een nieuwe regel. **Font** neemt de naam van een lettertype op je computer.
- **Shader Letters** zijn dezelfde woorden, gevuld met de shader, of met de clip in **3Dster FX**.
- Een ster, een hart, een ring, een bliksemschicht, een blok, een pijl en een zeshoek staan aan het eind van het menu.
- Met Model op **My File** wordt een `.svg`-tekening op **File** een massieve vorm. Zet de tekst erin eerst om in paden en ontkoppel de klonen (`<use>`).

## Oudejaarsavond

De zes shaders van het pack **Countdown** tellen af naar middernacht op oudejaarsavond en wensen daarna een gelukkig nieuwjaar. Ze gebruiken de klok van je computer: controleer of die goed staat.

## Goed om te weten

- **Volgt het de muziek niet?** Kies in Resolume onder Preferences, Audio je apparaat bij **Audio Input Device** en de kanalen ervan bij **External Audio FFT Input**. Zet daarna **Sound From** op **External**, of draai **Music** open.
- **De eerste keer:** een shader die nog nooit op deze computer heeft gedraaid, kan even haperen. Druk vóór de show één keer door je scènes heen, daarna loopt het soepel.
- **3Dster FX** heeft beide bestanden in dezelfde map nodig.
- **Andere computer:** zet je modellen in een map met de naam `models` naast de twee pluginbestanden.
- **Updates:** één keer per dag vraagt 3Dster aan GitHub of er een nieuwere versie is. Het stuurt alleen zijn versienummer mee. Zoals bij elke webpagina ziet GitHub ook je internetadres. Er wordt niets vanzelf gedownload. Uitzetten: open de groep met het versienummer, onder **Drive**, en druk op **Check: On**.
- **Verwijderen:** wis beide bestanden en de map `%LOCALAPPDATA%\3Dster`.
- **Flitsen:** 3Dster is gemaakt voor hoogstens drie grote flitsen (over meer dan een kwart van het beeld) per seconde. We controleren dat met een eigen meter, niet met een gecertificeerde. Bekijk je eigen show voordat je hem voor publiek speelt.

## Kortom

3D-modellen + shaders die je muziek spelen. Sleep je eigen bestand erin of begin met de 38 modellen die erbij zitten. 163 shaders, 76 scènes, 11 looks, zes figuren die op de beat dansen. Gratis en open source.
