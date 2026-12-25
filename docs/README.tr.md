# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · **Türkçe**

> Makine çevirisi; henüz anadili konuşan biri tarafından gözden geçirilmedi. Özgün sürüm İngilizce olandır ([README.md](../README.md)).

**Her seferinde yeni bir manzara.**

WindowSeat, Windows masaüstünüze hareketli bir duvar kağıdı (gün batımında geçen bir tren ya da bir gölün üzerine yağan kar gibi kısa, döngülü bir video) verir ve bunu sizin için otomatik olarak değiştirir. Her duvar kağıdı, herhangi biri tekrar etmeden önce bir kez gösterilir.

> **Durum: geliştirme tamamlandı.** Sürüm 1, [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J)'da ve [sürümler sayfasında](../../../releases) mevcut. winget sürümü inceleme bekliyor.

---

## Neye ihtiyacınız var

- **Windows 10 veya Windows 11** yüklü bir bilgisayar
- İnternet bağlantısı **yalnızca yükleme sırasında**. Sonrasında her şey çevrimdışı çalışır.

WindowSeat, videoları oynatmak için ücretsiz [Lively Wallpaper](https://github.com/rocksdanister/lively) uygulamasını kullanır. Sizde yoksa WindowSeat, yükleyebilmeniz için [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7) sayfasını açar.

## Yükleme

Bir yol seçin. Üçü de ücretsizdir ve aynı uygulamayı verir.

- **Microsoft Store** (en kolayı): [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J)'da WindowSeat'i açın ve **Al**'a tıklayın.
- **winget**: Terminal'i açın ve `winget install SaadAgaria.WindowSeat` yazın. *(İnceleme bekleniyor. Henüz mevcut değil.)*
- **İndirme**: **`Windowseat-Setup.exe`** dosyasını [Sürümler sayfasından](../../../releases) indirin ve üzerine çift tıklayın.
  - Windows *"Windows bilgisayarınızı korudu"* derse **Ek bilgi**'ye, ardından **Yine de çalıştır**'a tıklayın. Bu ileti, henüz yaygın olarak tanınmayan yeni uygulamalar için çıkar. WindowSeat'in tüm kodunu bu sayfada okuyabilirsiniz.

Yönetici parolasına ihtiyacınız yok.

WindowSeat'i ilk kez açtığınızda bir karşılama ekranı iki şey sorar:

1. **Duvar kağıdı ne zaman değişsin?**
2. **Başlangıç duvar kağıdı paketi indirilsin mi?** Kamu malı duvar kağıtlarından oluşan ücretsiz bir koleksiyondur (boyutu kutunun yanında yazar). Kutu başta işaretli değildir: bu duvar kağıtlarını istiyorsanız işaretleyin. Yalnızca kendi videolarınızı kullanacaksanız boş bırakın.

**Başla**'ya tıklayın; ilk duvar kağıdınız görünür.

## WindowSeat uygulaması

Başlat menüsünden **WindowSeat**'i açın. Her şey tek bir yerde:

- **Duvar kağıtları**: Klasörünüzdeki tüm duvar kağıtlarını görün, önizleyin ve beğendiğinizi hemen ayarlayın.
- **Ayarlar**: Duvar kağıtlarının ne zaman ve nasıl değişeceğini seçin.
- **Daha fazla duvar kağıdı bul**: iyi web siteleri ve benim kendi önerilerim.
- **Hakkında**: sürüm, katkı verenler ve lisans.

Uygulamayı açık tutmanız gerekmez. Kapattıktan sonra da duvar kağıtları değişmeye devam eder.

## Ne zaman değişeceğini seçin

Uygulamada **Ayarlar**'a gidin ve birini seçin:

| Seçenek | Ne olur |
|---|---|
| **Bilgisayarımı uyandırdığımda veya kilidini açtığımda** *(varsayılan)* | Bilgisayarı açtığınızda, uyandırdığınızda veya kilidini açtığınızda yeni bir duvar kağıdı |
| **Günde bir kez** | Günde bir yeni duvar kağıdı |
| **Birkaç saatte bir** | Kaç saat olacağını siz seçersiniz |
| **Yalnızca bilgisayarı açtığımda** | Yalnızca oturum açtıktan sonra yeni bir duvar kağıdı |
| **Hiçbir zaman (kendim değiştiririm)** | İstediğiniz zaman **Duvar kağıdını şimdi değiştir**'i kullanın |

Otomatik değişiklikleri bir süreliğine durdurmak için **Hiçbir zaman (kendim değiştiririm)** seçeneğini seçin. Yeniden açmak istediğinizde her zamanki seçeneğinizi seçin ve **Kaydet**'e tıklayın.

## Duvar kağıdı ekleme veya kaldırma

- **Kendinizinkini ekleyin:** Uygulamada **Duvar kağıdı klasörümü aç**'a tıklayın ve içine video dosyaları (`.mp4`, `.webm`) bırakın. WindowSeat bunları otomatik olarak bulur.
- **Birini kaldırın:** O klasörden silin.
- **Tüm başlangıç duvar kağıtlarını kaldırın:** **Starter pack** klasörünü silin.
- **Başlangıç duvar kağıtlarını sonra alın:** Uygulamanın Duvar kağıtları sayfasında **Başlangıç duvar kağıtlarını indir**'e tıklayın.

## Daha fazla duvar kağıdı bulun

Uygulamada **Daha fazla duvar kağıdı bul**'u açın veya şu sayfaları açın (İngilizce):

- [Duvar kağıdı için en iyi web siteleri](wallpaper-sites.md): canlı duvar kağıdı indirmek için iyi yerler ve bunu yaparken güvende kalma yolları.
- [Önerilerim](my-recommendations.md): en sevdiğim canlı duvar kağıtları; her birinin indirilebileceği sayfaya bağlantısı var.

Bir video indirin ve duvar kağıdı klasörünüze bırakın. Bu kadar.

## Hemen değiştirin

- Uygulamada veya Başlat menüsünde **Duvar kağıdını şimdi değiştir**'e tıklayın veya
- **Ctrl + Alt + W** tuşlarına basın.

## Erişilebilirlik

- WindowSeat'in tamamını klavyeyle kullanabilirsiniz.
- Windows Narrator ve diğer ekran okuyucularla çalışır. Yalnızca Narrator ile denendi.
- Windows yüksek karşıtlık ayarına uyar ve sağdan sola yazılan dilleri destekler. Denenen dil Arapça'dır.
- 13 dilde kullanılabilir.
- Video önizlemesi yalnızca bakmak içindir. Gösterdiği her şeyi liste ve düğmelerden yapabilirsiniz.
- Duvar kağıdını değiştirmek için herhangi bir yerden **Ctrl + Alt + W** tuşlarına basın.

## Kaldırma

Windows'ta **Ayarlar → Uygulamalar → Yüklü uygulamalar**'ı açın, **WindowSeat**'i bulun ve **Kaldır**'a tıklayın. WindowSeat, eklediği her şeyi kaldırır. Lively Wallpaper yüklü kalır; isterseniz onu da aynı şekilde kaldırabilirsiniz.

## Gizliliğiniz

- WindowSeat **kendi kendine asla internete bağlanmaz**. Hesap, reklam, izleme ve güncelleme denetimi yoktur.
- Yalnızca bir durumda çevrimiçi olur ve yalnızca siz kabul ederseniz: başlangıç duvar kağıdı paketini bu projenin GitHub sayfasından indirmek için.
- **Lively Wallpaper'ı edin** düğmesine tıklamak, tarayıcıda Lively'nin Microsoft Store sayfasını açar. WindowSeat sizin için Lively'yi yüklemez.
- Başlangıç paketi, açılmadan önce bir parmak izi (SHA256) ile denetlenir. Tam olarak eşleşmezse silinir; böylece yalnızca bizim yayımladığımız dosyaları alırsınız.
- Duvar kağıtlarınız ve ayarlarınız bilgisayarınızda kalır.
- Yalnızca kullanıcı hesabınızla çalışır, hiçbir zaman yönetici olarak çalışmaz.
- Microsoft Store veya winget'ten yüklerseniz, bunlar WindowSeat'i sizin için güncelleyebilir. Bunu WindowSeat değil, Store veya winget yapar.
- Lively Wallpaper, kendi güncelleme denetimi olan ayrı bir uygulamadır. Ayrıntılar için [Lively'nin sayfasına](https://github.com/rocksdanister/lively) bakın.

## Sorular

**Bilgisayarımı yavaşlatır veya pili tüketir mi?**
Bir oyun ya da tam ekran uygulama açıkken Lively videoyu duraklatır; Lively'nin ayarlarından pilde de duraklatmasını sağlayabilirsiniz. WindowSeat'in kendisi, duvar kağıdını değiştirirken yalnızca yaklaşık bir saniye çalışır. Uygulama yalnızca siz açık tuttuğunuz sürece çalışır.

**İki ekranım var. Ne olur?**
Tüm ekranlarda aynı duvar kağıdını ya da her ekranda farklı bir tane gösterebilirsiniz (Ayarlar'da).

**Kendi fotoğraflarımı kullanabilir miyim?**
Evet. Lively oynatabildiği sürece resimler ve GIF'ler de çalışır.

## Katkıda bulunma

Çeviriler, duvar kağıdı önerileri ve hata bildirimleri çok değerlidir. [CONTRIBUTING.md](../CONTRIBUTING.md) dosyasına bakın (İngilizce). Yardım etmenin en kolay yolu kendi dilinizdeki çeviriyi kontrol etmektir.

## Katkı verenler

- **Saad Agaria** tarafından yapıldı.
- Duvar kağıdı oynatma, rocksdanister'ın [Lively Wallpaper](https://github.com/rocksdanister/lively) uygulamasıyla yapılır.
- Başlangıç paketindeki her duvar kağıdı kamu malıdır. Her birinin yazarı ve kaynağı [`packs/starter/pack.csv`](../packs/starter/pack.csv) dosyasında ve Starter pack klasörünüzdeki `credits.txt` içinde yazar.
- Öneri sayfalarındaki duvar kağıtları yaratıcılarına aittir ve WindowSeat'e dahil değildir.

## Lisans

WindowSeat'in kodu [Apache 2.0 Lisansı](../LICENSE) ile yayımlanmıştır. Katkı verenler için [NOTICE](../NOTICE) dosyasına bakın.
