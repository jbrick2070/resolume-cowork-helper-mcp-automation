# 3Dster: guida rapida

**Trascina un modello 3D qualsiasi e suonerà con la tua musica.** Gratuito, per Resolume Avenue e Arena 7.4 o successivo su Windows. I nomi dei controlli sono in inglese in tutti i paesi; questa pagina spiega che cosa fanno.

## Installazione

1. Chiudi Resolume.
2. Copia `3Dster.dll` e `3DsterFX.dll` in `Documents\Resolume Avenue\Extra Effects`. Con Arena la cartella si chiama `Resolume Arena`. Se `Extra Effects` manca, creala.
3. Avvia Resolume. **3Dster** è sotto Sources, **3Dster FX** sotto Effects.

## Il primo minuto

1. Trascina **3Dster** su una clip vuota. Gira da solo. Imposta **Sound From** su **External** e si muove con il tuo ingresso audio. Per la musica che suona in una clip di Resolume, lascialo su **Composition**.
2. Premi **Next Scene**. Ognuna delle 76 scene regola insieme aspetto, luce e movimento.
3. Premi **Next Model** per uno dei 38 modelli, o trascina il tuo file 3D su **File**.
4. Premi **Next Shader** per una delle 163 immagini in movimento sullo sfondo. Con **No Model** nel menu Model vedi solo lo shader.
5. Scegli il modello **Robot** e la scena **Dance Floor**. Trova il ritmo e balla.

## I controlli

| controllo | che cosa fa |
|---|---|
| **Drive** | spinge il modello: a mano, con un fader o con una banda del suono |
| **Music**, **Listen To**, **Sound From** | quanto segue il suono da solo, che cosa ascolta (bassi, medi, alti o tutto) e da dove viene il suono |
| **Auto** | passa da solo ai prossimi shader, modelli o scene quando la musica riparte |
| **Look**, **Skin** | il materiale, da cromo e vetro al disegno tecnico, e sopra un motivo preso dalla scienza |
| **Size**, **Spin** | quanto è grande e da che parte gira. Al centro Spin sta fermo |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | smontano e deformano l'oggetto |
| **Copies**, **Array**, **Echo** | fino a 40 copie, come sono disposte, e il ritmo che le attraversa |
| **Dance**, **Play**, **Smooth** | quale ballo, a che velocità e con quanta morbidezza si muove |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | luce e colore |
| **Floor**, **Mirror**, **Level** | un palco lucido, quanto dello shader si vede nel metallo, e la luminosità dello shader |

## I tuoi modelli

- `.glb` è la scelta più sicura: colori, immagini, ossa e balli sono compresi.
- Anche `.gltf`, `.fbx` e `.obj` portano i colori, se le loro immagini sono lì accanto. `.stl` è solo la forma.
- Converti testi e curve in mesh prima di esportare, e nascondi il pavimento dello studio.
- Un materiale il cui nome contiene `screen` mostra la clip o lo shader.
- Se un file non si può leggere, il motivo compare accanto a **File**.

## Capodanno

I sei shader del pacchetto **Countdown** contano fino alla mezzanotte di San Silvestro e poi augurano buon anno. Usano l'orologio del computer: controlla che sia giusto.

## Buono a sapersi

- **Non segue la musica?** In Resolume, sotto Preferences, Audio, scegli il tuo dispositivo in **Audio Input Device** e i suoi canali in **External Audio FFT Input**. Poi imposta **Sound From** su **External**, o alza **Music**.
- **La prima volta:** uno shader che non ha mai girato su questo computer può incepparsi per un attimo. Passa una volta tutte le tue scene prima dello show, poi resta fluido.
- **3Dster FX** ha bisogno dei due file nella stessa cartella.
- **Un altro computer:** metti i tuoi modelli in una cartella chiamata `models` accanto ai due file del plugin.
- **Rimuoverlo:** elimina i due file e la cartella `%LOCALAPPDATA%\3Dster`.
- **Lampi:** 3Dster è fatto per restare sotto i tre lampi al secondo su un quarto dell'immagine. Lo controlliamo con un nostro misuratore, non con uno certificato.

## In breve

Modelli 3D + shader che suonano la tua musica. Trascina il tuo file o comincia con i 38 modelli inclusi. 163 shader, 76 scene, 11 aspetti, sei personaggi che ballano a ritmo. Gratuito e open source.
