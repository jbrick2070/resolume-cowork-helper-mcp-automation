# 3Dster: kısa kılavuz

**Herhangi bir 3B modeli bırakın, müziğinize eşlik etsin.** Ücretsiz; Windows'ta Resolume Avenue ve Arena 7.4 veya daha yenisi için. Ayarların adları her ülkede İngilizcedir; bu sayfa ne yaptıklarını anlatır.

## Kurulum

1. Resolume'u kapatın.
2. `3Dster.dll` ve `3DsterFX.dll` dosyalarını `Documents\Resolume Avenue\Extra Effects` klasörüne kopyalayın. Arena'da klasörün adı `Resolume Arena`. `Extra Effects` yoksa oluşturun.
3. Resolume'u açın. **3Dster** Sources altında, **3Dster FX** Effects altındadır.

## İlk dakika

1. **3Dster**'ı boş bir klibe sürükleyin. Kendiliğinden döner. **Sound From** (**Sound** bölümünde) ayarını **External** yapın, ses girişinizle birlikte hareket eder. Müzik bir Resolume klibinde çalıyorsa **Composition** olarak bırakın.
2. **Next Scene** düğmesine basın. 76 sahnenin her biri görünümü, ışığı ve hareketi birlikte ayarlar.
3. 38 modelden biri için **Next Model** düğmesine basın ya da Model ayarını **My File** yapıp kendi 3B dosyanızı **File** üzerine sürükleyin.
4. Arkadaki 163 hareketli görüntüden biri için **Next Shader** düğmesine basın. Model menüsünde **No Model** seçilince yalnızca shader görünür.
5. **Robot** modelini ve **Dance Floor** sahnesini seçin. Ritmi bulur ve dans eder.

## Ayarlar

Ayarların çoğu **Sound** ve **Look** gibi açılır bölümlerdedir. Açmak için bölüme tıklayın.

| ayar | ne yapar |
|---|---|
| **Drive** | modeli iter: elle, bir fader ile ya da sesin bir bandıyla |
| **Music**, **Listen To**, **Sound From** | sesi kendiliğinden ne kadar izlediği, neyi dinlediği (bas, orta, tiz ya da hepsi) ve sesin nereden geldiği |
| **Auto** | müzik yeniden girince kendiliğinden sonraki shader, model ya da sahneye geçer |
| **Random**, **Random Back** | tek basışta başka bir model, shader, görünüm, renk ve biçim, sonra yine geri. **Keep** bölümündeki anahtarlar bir kısmı olduğu gibi tutar |
| **Look**, **Skin** | krom ve camdan teknik çizime kadar malzeme ve üzerinde bilimden bir desen |
| **Size**, **Spin** | ne kadar büyük olduğu ve hangi yöne döndüğü. Spin ortada durur |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | biçimi parçalar ve büker |
| **Copies**, **Array**, **Echo** | 40'a kadar kopya, dizilişleri ve aralarından geçen ritim |
| **Object Turn**, **Object Spin**, **Copy Step** | her kopyayı kendi ekseninde çevirir, sürekli döndürür ve her kopyayı bir öncekinden biraz daha fazla çevirir |
| **Scene Turn**, **Scene Spin**, **Face Camera**, **Solo** | tüm sahnenin çevresinde döner, her kopyanın yüzünü size dönük tutar ve tek bir kopyayı önde, yalnız gösterir |
| **Camera** | müzikle birlikte kendiliğinden hareket eder. **Orbit** ön tarafın çevresinde salınır, **Push In** yaklaşır ve bir vuruşta varır, **Fly Past** çok yakından geçer, **Cuts** bir vuruşta yeni bir açıya atlar, **Director** ise hepsini karıştırır |
| **Text**, **Font**, **Depth** | katı model olarak sözcükler: ne yazdığı, yazı tipi ve kalınlığı |
| **Dance**, **Play**, **Smooth** | hangi dans, ne kadar hızlı ve ne kadar yumuşak |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | ışık ve renk |
| **Floor**, **Mirror**, **Level** | parlak bir sahne zemini, metalin shader'ı ne kadar yansıttığı ve shader'ın parlaklığı |

## Kendi modelleriniz

- En güvenli seçim `.glb`: renkler, resimler, kemikler ve en çok sekiz dans birlikte gelir; şekil anahtarları (morph targets) gelmez.
- `.gltf`, `.fbx` ve `.obj` da, resimleri yanlarında duruyorsa renkleriyle gelir. `.stl` yalnızca biçimdir.
- Dışa aktarmadan önce yazıları ve eğrileri mesh'e çevirin ve stüdyo zeminini gizleyin.
- Adında `screen` geçen bir malzeme klibi ya da shader'ı gösterir.
- Bir dosya okunamazsa nedeni **File** yanında yazar.

## Sözcükler ve şekiller

- Model menüsünden **Your Words** seçeneğini seçin ve **Text** alanına yazın. `|` yeni satır başlatır. **Font** bilgisayarınızdaki bir yazı tipinin adını alır.
- **Shader Letters** aynı sözcüklerdir; içleri shader ile, **3Dster FX** içinde ise kliple dolar.
- Yıldız, kalp, halka, şimşek, blok, ok ve altıgen menünün sonundadır.
- Model **My File** iken **File** üzerine bırakılan bir `.svg` çizimi katı bir şekle dönüşür. Önce içindeki yazıyı yollara çevirin ve klonlarını (`<use>`) çözün.

## Yılbaşı gecesi

**Countdown** paketindeki altı shader yılbaşı gecesi gece yarısına kadar geri sayar, sonra mutlu yıllar diler. Bilgisayarınızın saatini kullanırlar: doğru olduğundan emin olun.

## Bilmekte yarar var

- **Müziği izlemiyor mu?** Resolume'da Preferences, Audio altında **Audio Input Device** için aygıtınızı, **External Audio FFT Input** için kanallarını seçin. Sonra **Sound From** ayarını **External** yapın ya da **Music** ayarını yükseltin.
- **İlk seferinde:** bu bilgisayarda hiç çalışmamış bir shader bir an takılabilir. Gösteriden önce sahnelerinizin hepsinden bir kez geçin, sonrasında akıcı çalışır.
- **3Dster FX** için iki dosya da aynı klasörde olmalı.
- **Başka bir bilgisayar:** modellerinizi iki eklenti dosyasının yanındaki `models` adlı klasöre koyun.
- **Güncellemeler:** 3Dster günde bir kez GitHub'a daha yeni bir sürüm olup olmadığını sorar. Yalnızca kendi sürüm numarasını gönderir. Her web sayfasında olduğu gibi GitHub internet adresinizi de görür. Hiçbir şey kendiliğinden indirilmez. Kapatmak için **Drive** altında sürüm numarasını taşıyan bölümü açın ve **Check: On** düğmesine basın.
- **Kaldırma:** iki dosyayı ve `%LOCALAPPDATA%\3Dster` klasörünü silin.
- **Yanıp sönme:** 3Dster, saniyede en çok üç büyük parlama (görüntünün dörtte birinden geniş) olacak şekilde yapılmıştır. Bunu sertifikalı bir aletle değil, kendi ölçerimizle denetliyoruz. Seyirci önüne çıkmadan önce kendi gösterinizi izleyin.

## Kısaca

Müziğinizi çalan 3B modeller + shader'lar. Kendi dosyanızı bırakın ya da içindeki 38 modelle başlayın. 163 shader, 76 sahne, 11 görünüm, ritimle dans eden altı figür. Ücretsiz ve açık kaynak.
