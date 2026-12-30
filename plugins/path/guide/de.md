# 3Dster: Kurzanleitung

**Zieh ein beliebiges 3D-Modell hinein, und es spielt zu deiner Musik mit.** Kostenlos, für Resolume Avenue und Arena ab 7.4 unter Windows. Die Regler heißen in jedem Land englisch; diese Seite sagt, was sie tun.

## Installieren

1. Schließe Resolume.
2. Kopiere `3Dster.dll` und `3DsterFX.dll` nach `Documents\Resolume Avenue\Extra Effects`. Bei Arena heißt der Ordner `Resolume Arena`. Fehlt `Extra Effects`, lege den Ordner an.
3. Starte Resolume. **3Dster** steht unter Sources, **3Dster FX** unter Effects.

## Die erste Minute

1. Zieh **3Dster** auf einen leeren Clip. Es dreht sich von selbst. Stell **Sound From** (in der Gruppe **Sound**) auf **External**, dann bewegt es sich zu deinem Toneingang. Für Musik, die in einem Clip von Resolume läuft, lass es auf **Composition**.
2. Drück **Next Scene**. Jede der 76 Szenen stellt Aussehen, Licht und Bewegung zusammen ein.
3. Drück **Next Model** für eines von 38 Modellen, oder stell Model auf **My File** und zieh deine eigene 3D-Datei auf **File**.
4. Drück **Next Shader** für eines von 163 bewegten Bildern dahinter. Mit **No Model** im Menü Model siehst du den Shader allein.
5. Wähle das Modell **Robot** und die Szene **Dance Floor**. Er findet den Beat und tanzt.

## Die Regler

Die meisten Regler liegen in aufklappbaren Gruppen, zum Beispiel **Sound** und **Look**. Ein Klick öffnet sie.

| Regler | was er tut |
|---|---|
| **Drive** | treibt das Modell an: von Hand, mit einem Fader oder mit einem Band des Tons |
| **Music**, **Listen To**, **Sound From** | wie stark es dem Ton von selbst folgt, worauf es hört (Bässe, Mitten, Höhen oder alles) und woher der Ton kommt |
| **Auto** | geht von selbst durch Shader, Modelle oder Szenen weiter, wenn die Musik wieder einsetzt |
| **Random**, **Random Back** | mit einem Druck anderes Modell, anderer Shader, anderer Look, andere Farbe und Form, und wieder zurück. Die Schalter in der Gruppe **Keep** halten einen Teil fest |
| **Look**, **Skin** | das Material, von Chrom und Glas bis Blaupause, und darauf ein Muster aus der Wissenschaft |
| **Size**, **Spin** | wie groß, und wohin es sich dreht. In der Mitte steht Spin still |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | zerlegen und verbiegen die Form |
| **Copies**, **Array**, **Echo** | bis zu 40 Kopien, ihre Anordnung, und der Beat, der durch sie läuft |
| **Object Turn**, **Object Spin**, **Copy Step** | drehen jede Kopie um ihre eigene Achse, lassen sie weiterdrehen, und drehen jede Kopie etwas weiter als die vorige |
| **Scene Turn**, **Scene Spin**, **Face Camera**, **Solo** | führen um die ganze Szene herum, halten jede Kopie zu dir gewandt, und zeigen eine Kopie allein, ganz vorn |
| **Camera** | bewegt sich von selbst mit der Musik. **Orbit** schwingt um die Vorderseite, **Push In** kommt näher und ist genau auf dem Beat da, **Fly Past** zieht dicht vorbei, **Cuts** springt auf dem Beat zu einem neuen Blickwinkel, und **Director** mischt alles |
| **Text**, **Font**, **Depth** | Wörter als festes Modell: was dasteht, die Schrift, und wie dick sie sind |
| **Dance**, **Play**, **Smooth** | welcher Tanz, wie schnell, und wie weich es sich bewegt |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | Licht und Farbe |
| **Floor**, **Mirror**, **Level** | eine spiegelnde Bühne, wie viel vom Shader das Metall zeigt, und wie hell der Shader ist |

## Eigene Modelle

- `.glb` ist die sicherste Wahl: Farben, Bilder, Knochen und bis zu acht Tänze kommen mit, Shape Keys (Morph Targets) nicht.
- `.gltf`, `.fbx` und `.obj` bringen ihre Farben auch mit, wenn ihre Bilder daneben liegen. `.stl` ist nur die Form.
- Wandle Text und Kurven vor dem Export in ein Mesh um, und blende den Studioboden aus.
- Ein Material, dessen Name `screen` enthält, zeigt den Clip oder den Shader.
- Lässt sich eine Datei nicht lesen, steht der Grund neben **File**.

## Wörter und Formen

- Wähle **Your Words** im Menü Model und tippe in **Text**. `|` beginnt eine neue Zeile. **Font** nimmt den Namen einer Schrift auf deinem Computer.
- **Shader Letters** sind dieselben Wörter, gefüllt mit dem Shader, oder in **3Dster FX** mit dem Clip.
- Stern, Herz, Ring, Blitz, Block, Pfeil und Sechseck stehen am Ende des Menüs.
- Steht Model auf **My File**, wird eine `.svg`-Zeichnung auf **File** zu einer festen Form. Wandle vorher ihren Text in Pfade um und löse ihre Klone (`<use>`) auf.

## Silvester

Die sechs Shader des Packs **Countdown** zählen bis Mitternacht an Silvester herunter und wünschen dann ein frohes neues Jahr. Sie nehmen die Uhr deines Computers: Prüfe, ob sie richtig geht.

## Gut zu wissen

- **Es folgt der Musik nicht?** Wähle in Resolume unter Preferences, Audio dein Gerät bei **Audio Input Device** und seine Kanäle bei **External Audio FFT Input**. Stell dann **Sound From** auf **External**, oder dreh **Music** auf.
- **Beim ersten Mal:** Ein Shader, der auf diesem Computer noch nie lief, kann einen Moment haken. Drück vor dem Auftritt einmal durch deine Szenen, danach läuft es flüssig.
- **3Dster FX** braucht beide Dateien im selben Ordner.
- **Anderer Computer:** Leg deine Modelle in einen Ordner namens `models` neben die beiden Plugin-Dateien.
- **Updates:** Einmal am Tag fragt 3Dster bei GitHub nach einer neueren Version. Es sendet nur seine Versionsnummer. Wie bei jeder Webseite sieht GitHub auch deine Internetadresse. Nichts wird von selbst heruntergeladen. Zum Abschalten öffne die Gruppe mit der Versionsnummer, unter **Drive**, und drück auf **Check: On**.
- **Entfernen:** Lösche beide Dateien und den Ordner `%LOCALAPPDATA%\3Dster`.
- **Blitze:** 3Dster ist für höchstens drei große Blitze (über ein Viertel des Bildes) pro Sekunde gebaut. Wir prüfen das mit einem eigenen Messgerät, nicht mit einem zertifizierten. Sieh dir deine Show an, bevor du sie vor Publikum spielst.

## Kurz gesagt

3D-Modelle + Shader, die deine Musik spielen. Zieh deine eigene Datei hinein oder fang mit den 38 Modellen an, die dabei sind. 163 Shader, 76 Szenen, 11 Looks, sechs Figuren, die auf den Beat tanzen. Kostenlos und Open Source.
