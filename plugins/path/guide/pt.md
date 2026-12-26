# 3Dster: guia rápido

**Solte qualquer modelo 3D e ele toca junto com a sua música.** Grátis, para Resolume Avenue e Arena 7.4 ou mais recente, no Windows. Os nomes dos controles são em inglês em todos os países; esta página explica o que eles fazem.

## Instalar

1. Feche o Resolume.
2. Copie `3Dster.dll` e `3DsterFX.dll` para `Documents\Resolume Avenue\Extra Effects`. No Arena, a pasta se chama `Resolume Arena`. Se `Extra Effects` não existir, crie-a.
3. Abra o Resolume. **3Dster** está em Sources e **3Dster FX** em Effects.

## O primeiro minuto

1. Arraste **3Dster** para um clipe vazio. Ele gira sozinho. Ponha **Sound From** em **External** e ele se move com a sua entrada de som. Para música que toca num clipe do Resolume, deixe em **Composition**.
2. Aperte **Next Scene**. Cada uma das 76 cenas ajusta visual, luz e movimento de uma vez.
3. Aperte **Next Model** para ver um dos 38 modelos, ou arraste o seu próprio arquivo 3D para **File**.
4. Aperte **Next Shader** para pôr atrás uma das 163 imagens em movimento. Com **No Model** no menu Model, aparece só o shader.
5. Escolha o modelo **Robot** e a cena **Dance Floor**. Ele encontra a batida e dança.

## Os controles

| controle | o que faz |
|---|---|
| **Drive** | empurra o modelo: com a mão, com um fader ou com uma faixa do som |
| **Music**, **Listen To**, **Sound From** | quanto ele segue o som sozinho, o que ele ouve (graves, médios, agudos ou tudo) e de onde vem o som |
| **Auto** | passa sozinho para os próximos shaders, modelos ou cenas quando a música volta |
| **Look**, **Skin** | o material, de cromo e vidro a desenho técnico, e por cima um padrão da ciência |
| **Size**, **Spin** | o tamanho e para que lado gira. No meio, Spin fica parado |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | desmontam e deformam o objeto |
| **Copies**, **Array**, **Echo** | até 40 cópias, como ficam dispostas, e a batida que passa por elas |
| **Dance**, **Play**, **Smooth** | qual dança, com que velocidade e com que suavidade se move |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | luz e cor |
| **Floor**, **Mirror**, **Level** | um palco polido, quanto do shader o metal reflete, e o brilho do shader |

## Seus próprios modelos

- `.glb` é a escolha mais segura: cores, imagens, ossos e danças vêm junto.
- `.gltf`, `.fbx` e `.obj` também trazem as cores, se as imagens estiverem ao lado. `.stl` é só a forma.
- Converta textos e curvas em malha antes de exportar, e esconda o chão do estúdio.
- Um material cujo nome contém `screen` mostra o clipe ou o shader.
- Se um arquivo não puder ser lido, o motivo aparece ao lado de **File**.

## Réveillon

Os seis shaders do pacote **Countdown** contam até a meia-noite do dia 31 de dezembro e depois desejam um feliz ano novo. Eles usam o relógio do seu computador: veja se está certo.

## Bom saber

- **Não segue a música?** No Resolume, em Preferences, Audio, escolha o seu aparelho em **Audio Input Device** e os canais dele em **External Audio FFT Input**. Depois ponha **Sound From** em **External**, ou aumente **Music**.
- **Na primeira vez:** um shader que nunca rodou neste computador pode engasgar por um instante. Passe uma vez pelas suas cenas antes do show, e depois tudo roda liso.
- **3Dster FX** precisa dos dois arquivos na mesma pasta.
- **Outro computador:** ponha os seus modelos numa pasta chamada `models` ao lado dos dois arquivos do plugin.
- **Remover:** apague os dois arquivos e a pasta `%LOCALAPPDATA%\3Dster`.
- **Flashes:** o 3Dster é feito para ficar abaixo de três flashes por segundo em um quarto da imagem. Verificamos isso com o nosso próprio medidor, que não é certificado.

## Em resumo

Modelos 3D + shaders que tocam a sua música. Solte o seu próprio arquivo ou comece com os 38 modelos incluídos. 163 shaders, 76 cenas, 11 visuais, seis personagens que dançam na batida. Grátis e de código aberto.
