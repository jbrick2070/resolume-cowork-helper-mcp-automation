# 3Dster: kısa kılavuz

**Herhangi bir 3B modeli bırakın, müziğinize eşlik etsin.** Ücretsiz; Windows'ta Resolume Avenue ve Arena 7.4 veya daha yenisi için. Ayarların adları her ülkede İngilizcedir; bu sayfa ne yaptıklarını anlatır.

## Kurulum

1. Resolume'u kapatın.
2. `3Dster.dll` ve `3DsterFX.dll` dosyalarını `Documents\Resolume Avenue\Extra Effects` klasörüne kopyalayın. Arena'da klasörün adı `Resolume Arena`. `Extra Effects` yoksa oluşturun.
3. Resolume'u açın. **3Dster** Sources altında, **3Dster FX** Effects altındadır.

## İlk dakika

1. **3Dster**'ı boş bir klibe sürükleyin. Kendiliğinden döner. **Sound From** ayarını **External** yapın, ses girişinizle birlikte hareket eder. Müzik bir Resolume klibinde çalıyorsa **Composition** olarak bırakın.
2. **Next Scene** düğmesine basın. 76 sahnenin her biri görünümü, ışığı ve hareketi birlikte ayarlar.
3. 38 modelden biri için **Next Model** düğmesine basın ya da kendi 3B dosyanızı **File** üzerine sürükleyin.
4. Arkadaki 163 hareketli görüntüden biri için **Next Shader** düğmesine basın. Model menüsünde **No Model** seçilince yalnızca shader görünür.
5. **Robot** modelini ve **Dance Floor** sahnesini seçin. Ritmi bulur ve dans eder.

## Ayarlar

| ayar | ne yapar |
|---|---|
| **Drive** | modeli iter: elle, bir fader ile ya da sesin bir bandıyla |
| **Music**, **Listen To**, **Sound From** | sesi kendiliğinden ne kadar izlediği, neyi dinlediği (bas, orta, tiz ya da hepsi) ve sesin nereden geldiği |
| **Auto** | müzik yeniden girince kendiliğinden sonraki shader, model ya da sahneye geçer |
| **Look**, **Skin** | krom ve camdan teknik çizime kadar malzeme ve üzerinde bilimden bir desen |
| **Size**, **Spin** | ne kadar büyük olduğu ve hangi yöne döndüğü. Spin ortada durur |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | biçimi parçalar ve büker |
| **Copies**, **Array**, **Echo** | 40'a kadar kopya, dizilişleri ve aralarından geçen ritim |
| **Dance**, **Play**, **Smooth** | hangi dans, ne kadar hızlı ve ne kadar yumuşak |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | ışık ve renk |
| **Floor**, **Mirror**, **Level** | parlak bir sahne zemini, metalin shader'ı ne kadar yansıttığı ve shader'ın parlaklığı |

## Kendi modelleriniz

- En güvenli seçim `.glb`: renkler, resimler, kemikler ve danslar birlikte gelir.
- `.gltf`, `.fbx` ve `.obj` da, resimleri yanlarında duruyorsa renkleriyle gelir. `.stl` yalnızca biçimdir.
- Dışa aktarmadan önce yazıları ve eğrileri mesh'e çevirin ve stüdyo zeminini gizleyin.
- Adında `screen` geçen bir malzeme klibi ya da shader'ı gösterir.
- Bir dosya okunamazsa nedeni **File** yanında yazar.

## Yılbaşı gecesi

**Countdown** paketindeki altı shader yılbaşı gecesi gece yarısına kadar geri sayar, sonra mutlu yıllar diler. Bilgisayarınızın saatini kullanırlar: doğru olduğundan emin olun.

## Bilmekte yarar var

- **Müziği izlemiyor mu?** Resolume'da Preferences, Audio altında **Audio Input Device** için aygıtınızı, **External Audio FFT Input** için kanallarını seçin. Sonra **Sound From** ayarını **External** yapın ya da **Music** ayarını yükseltin.
- **İlk seferinde:** bu bilgisayarda hiç çalışmamış bir shader bir an takılabilir. Gösteriden önce sahnelerinizin hepsinden bir kez geçin, sonrasında akıcı çalışır.
- **3Dster FX** için iki dosya da aynı klasörde olmalı.
- **Başka bir bilgisayar:** modellerinizi iki eklenti dosyasının yanındaki `models` adlı klasöre koyun.
- **Kaldırma:** iki dosyayı ve `%LOCALAPPDATA%\3Dster` klasörünü silin.
- **Yanıp sönme:** 3Dster, görüntünün dörtte birinde saniyede üç parlamanın altında kalacak şekilde yapılmıştır. Bunu sertifikalı bir aletle değil, kendi ölçerimizle denetliyoruz.

## Kısaca

Müziğinizi çalan 3B modeller + shader'lar. Kendi dosyanızı bırakın ya da içindeki 38 modelle başlayın. 163 shader, 76 sahne, 11 görünüm, ritimle dans eden altı figür. Ücretsiz ve açık kaynak.
