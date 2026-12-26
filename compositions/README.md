# compositions/

## APC40_Visual_QA_148.avc

This is the stable, verified composition: a 1920 x 1080 visual twin of the
APC40 mkII with 148 layers, one column, three decks, and 148 native Text
Animator clips. It pairs with:

    ../controllers/APC 40 MK II - Visual QA.xml

Install the preset and enable the APC40 mkII as both MIDI input and output in
Preferences > MIDI. Choose `APC 40 MK II - Visual QA` in the preset list under
Shortcuts > Edit MIDI if it is not chosen already. If labels are dark on first
open, trigger column 1 once. Step by step: [INSTALL.md](../INSTALL.md).

Verified:

- Resolume Avenue 7.27.1
- composition SHA-256:
  `77ec3f05033522089ff727d32cd22234ea5f757cad368191e93cb1087a21a6de`
- preset SHA-256:
  `4628634b4fb9a9909a5b1ee9d7c9df1a759371cc7a90ce183d8bb4cc40d1abc5`
- 148 layers, 148 clips, one column, three decks
- no external media paths

The checksums are for the files as downloaded from GitHub. A git checkout on
Windows may change the line endings, and then the checksum is different.

## Electric Zentropa

`APC40MKII_Electric_Zentropa_Lost_Buttons.avc` and
`APC40MKII_Electric_Zentropa_True_Button_Toggles.avc` need 270 video clips that
are not included, so their on-screen controls stay empty. The
[front page](../README.md#electric-zentropa) says which edition is for what.

## Other compositions

All other compositions are under [`../beta/`](../beta/README.md). They are
experiments, not part of this verified stable release.
