# What is new in 3Dster

A show made with one version opens in every later one: names of knobs stay, and new shaders, models and scenes only ever come at the
end of their menus.

## 1.3.2

- A program that only reads the plugin file, like the upload page of a plugin shop, now finds its name and ID in it
- Nothing else is new. Shows, knobs, menus and pictures are those of 1.3.1

## 1.3.1

- Fixed: Resolume could crash when you changed tabs quickly in a show with many 3Dster clips
- Fixed: Resolume could crash when Copies changed while a Camera was on and every spin stood in the middle
- **Moves a little differently:** Ring and Swarm no longer jump after a full turn. Points and sparks are spread evenly over the whole model, also with
  many Copies
- Fixed: a damaged model file could crash Resolume. It is refused with a message now, or shown without the damaged part
- **Your own models:** a file that could not be read is read again when you pick it again, but not over and over. Hidden shapes of an `.svg` stay hidden.
  An `.fbx` or `.obj` file with more than 20 million triangles is refused with a message, not shown with a part missing. A long file name with an emoji works
- **The Plus Pack no longer switches your control file.** Opening the show leaves the MIDI, keyboard and OSC shortcuts you use as they are. With an
  APC40 mkII, choose its profile once: Shortcuts, Edit MIDI
- The countdown to New Year's Eve shows the right second, also a year ahead
- **Update check:** if the answer cannot be read, it asks again after an hour, not the next day
- **Installers:** when a step fails, everything is put back as it was. If something cannot be put back or removed, the installer says where it is
- Shows open as before: knobs, menus and their names are the same

## 1.3.0

- **Camera** (in the fold View): a camera that moves with the music. Orbit swings around the front, Push In comes closer and arrives on a beat,
  Fly Past passes close by, Cuts jumps to a new angle on a beat, and Director mixes them all and goes straight to a close shot when the music comes
  back in. It adds to your knobs, and it is Off at the start: every saved show looks as it did
- The installers put in everything with one press: the plugin, the Plus Pack and the profile for the APC40 mkII. "Only the plugin" leaves the rest out

## 1.2.1

- The panel shows which version you have, without opening anything: the fold Updates is called after it now, such as "3Dster 1.2.1", and stands right under Drive

## 1.2.0

- **Random**: another model, shader, look, colour and shape with one press, out of what goes well together. **Random Back** brings back what was
  there before, up to fifty times
- **Keep** (new fold): five switches that hold the model, shader, look, colors or shape still while Random changes the rest
- **Desktop Audio** (in the fold Sound, Windows only): follows whatever the computer is playing, in any program. Off at the start

## 1.1.0

Asked for by a user: turn an object on its own axis, and make words and shapes solid.

- **Object** (new fold): Object Turn, Object Tilt, Object Roll and Object Spin turn every copy on its own axis. Copy Step turns each copy
  a little further than the one before. Pivot tips it from its middle or from its feet
- **View** (new fold): Scene Turn and Scene Spin go round the whole scene. Face Camera keeps every copy looking at you. Solo shows one copy alone, in front
- **Words** (new fold): type into Text and it becomes a solid model. `|` starts a new line, Font takes the name of an installed font, Depth makes it
  thinner or thicker while it plays. The sides are dark, so words can be read in front of anything. Arabic, Hebrew, Thai, Hindi, Chinese, Japanese and
  Korean words work, too
- Nine new entries at the end of the Model menu: Your Words, Shader Letters, Star, Heart, Ring, Bolt, Block, Arrow, Hexagon
- Your own `.svg` drawings on File, as solid shapes
- Sound and Look are folds now, so the panel is shorter
- **Updates** (new fold): once a day 3Dster asks GitHub whether there is a newer version. If there is, a button appears that opens the page; nothing
  is downloaded by itself. Only the version number is sent, and GitHub sees the internet address, as with any page. "Check: On" switches it off
  in every show

## 1.0.0

The first release: the source 3Dster and the effect 3Dster FX.

- 38 models inside, and your own `.glb`, `.gltf`, `.fbx`, `.obj` and `.stl` files
- 163 shaders in twelve packs, 76 scenes, 11 looks, 12 skins
- Follows the music by itself: from the sound input, from the clips of Resolume, or from its own clip
- Six figures that find the beat and dance on it
- Six countdowns for New Year's Eve
