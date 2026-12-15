# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · **Türkçe**

> Makine çevirisi; henüz anadili konuşan biri tarafından gözden geçirilmedi. Özgün sürüm İngilizce olandır ([README.md](../README.md)).

**Dizüstü bilgisayarınızı her açtığınızda yeni bir manzara.**

WindowSeat, Windows masaüstünüze hareketli bir duvar kağıdı (gün batımında geçen bir tren ya da bir gölün üzerine yağan kar gibi kısa, döngülü bir video) verir ve bunu sizin için otomatik olarak değiştirir. Her duvar kağıdı, herhangi biri tekrar etmeden önce bir kez gösterilir.

> **Durum: geliştirme aşamasında.** Henüz yüklenmeye hazır değil. Bu sayfa WindowSeat'in nasıl çalışacağını anlatır.

---

## Neye ihtiyacınız var

- **Windows 10 veya Windows 11** yüklü bir bilgisayar
- İnternet bağlantısı **yalnızca yükleme sırasında**. Sonrasında her şey çevrimdışı çalışır.

WindowSeat, videoları oynatmak için ücretsiz [Lively Wallpaper](https://github.com/rocksdanister/lively) uygulamasını kullanır. Sizde yoksa yükleyici onu sizin için resmi kaynağından alır.

## Yükleme

1. **`Windowseat-Setup.exe`** dosyasını [Sürümler sayfasından](../../../releases) indirin.
2. Üzerine çift tıklayın.
   - Windows *"Windows bilgisayarınızı korudu"* derse **Ek bilgi**'ye, ardından **Yine de çalıştır**'a tıklayın. Bu ileti, henüz yaygın olarak tanınmayan yeni uygulamalar için çıkar. WindowSeat'in tüm kodunu bu sayfada okuyabilirsiniz.
3. **Duvar kağıdının ne zaman değişeceğini** seçin.
4. Hazır bir ücretsiz duvar kağıdı koleksiyonu istiyorsanız **"Başlangıç duvar kağıdı paketini indir"** kutusu işaretli kalsın (boyutu kutunun yanında yazar). Yalnızca kendi videolarınızı kullanacaksanız işareti kaldırın.
5. **Yükle**'ye tıklayın.

Hepsi bu. Yönetici parolasına ihtiyacınız yok.

## Ne zaman değişeceğini seçin

Başlat menüsünden **WindowSeat Ayarları**'nı açın ve birini seçin:

| Seçenek | Ne olur |
|---|---|
| **Bilgisayarıma her döndüğümde** *(varsayılan)* | Bilgisayarı açtığınızda, uyandırdığınızda veya kilidini açtığınızda yeni bir duvar kağıdı |
| **Günde bir kez** | Günde bir yeni duvar kağıdı |
| **Birkaç saatte bir** | Kaç saat olacağını siz seçersiniz |
| **Yalnızca bilgisayarı açtığımda** | Yalnızca oturum açtıktan sonra yeni bir duvar kağıdı |
| **Hiçbir zaman (kendim değiştiririm)** | İstediğiniz zaman **Duvar kağıdını şimdi değiştir**'i kullanın |

## Duvar kağıdı ekleme veya kaldırma

- **Kendinizinkini ekleyin:** Ayarlar'da **Duvar kağıdı klasörümü aç**'a tıklayın ve içine video dosyaları (`.mp4`, `.webm`) bırakın. WindowSeat bunları otomatik olarak bulur.
- **Birini kaldırın:** O klasörden silin.
- **Tüm başlangıç duvar kağıtlarını kaldırın:** **Starter pack** klasörünü silin.
- **Başlangıç duvar kağıtlarını sonra alın:** Ayarlar'da **Başlangıç duvar kağıtlarını indir**'e tıklayın.

## Daha fazla duvar kağıdı bulun

Ayarlar'da **Daha fazla duvar kağıdı bul**'a tıklayın veya şu sayfaları açın (İngilizce):

- [Duvar kağıdı için en iyi web siteleri](wallpaper-sites.md): canlı duvar kağıdı indirmek için iyi yerler ve bunu yaparken güvende kalma yolları.
- [Önerilerim](my-recommendations.md): en sevdiğim canlı duvar kağıtları; her birinin indirilebileceği sayfaya bağlantısı var.

Bir video indirin ve duvar kağıdı klasörünüze bırakın. Bu kadar.

## Hemen değiştirin

- Başlat menüsünde **Duvar kağıdını şimdi değiştir**'e tıklayın veya
- **Ctrl + Alt + W** tuşlarına basın.

## Kaldırma

Windows'ta **Ayarlar → Uygulamalar → Yüklü uygulamalar**'ı açın, **WindowSeat**'i bulun ve **Kaldır**'a tıklayın. WindowSeat, eklediği her şeyi kaldırır. Lively Wallpaper yüklü kalır; isterseniz onu da aynı şekilde kaldırabilirsiniz.

## Gizliliğiniz

- WindowSeat **kendi kendine asla internete bağlanmaz**. Hesap, reklam, izleme ve güncelleme denetimi yoktur.
- Yalnızca iki durumda çevrimiçi olur ve yalnızca siz kabul ederseniz:
  - Sizde yoksa Lively'yi yüklemek için;
  - Başlangıç duvar kağıdı paketini bu projenin GitHub sayfasından indirmek için.
- Başlangıç paketi, açılmadan önce bir parmak izi (SHA256) ile denetlenir. Tam olarak eşleşmezse silinir; böylece yalnızca bizim yayımladığımız dosyaları alırsınız.
- Duvar kağıtlarınız ve ayarlarınız bilgisayarınızda kalır.
- Yalnızca kullanıcı hesabınızla çalışır, hiçbir zaman yönetici olarak çalışmaz.
- Lively Wallpaper, kendi güncelleme denetimi olan ayrı bir uygulamadır. Ayrıntılar için [Lively'nin sayfasına](https://github.com/rocksdanister/lively) bakın.

## Sorular

**Bilgisayarımı yavaşlatır veya pili tüketir mi?**
Bir oyun ya da tam ekran uygulama açıkken Lively videoyu duraklatır; Lively'nin ayarlarından pilde de duraklatmasını sağlayabilirsiniz. WindowSeat'in kendisi, duvar kağıdını değiştirirken yalnızca yaklaşık bir saniye çalışır.

**İki ekranım var. Ne olur?**
Tüm ekranlarda aynı duvar kağıdını ya da her ekranda farklı bir tane gösterebilirsiniz (Ayarlar'da).

**Kendi fotoğraflarımı kullanabilir miyim?**
Evet. Lively oynatabildiği sürece resimler ve GIF'ler de çalışır.

## Katkı verenler

- Duvar kağıdı oynatma, rocksdanister'ın [Lively Wallpaper](https://github.com/rocksdanister/lively) uygulamasıyla yapılır.
- Başlangıç paketindeki her duvar kağıdı kamu malıdır. Her birinin yazarı ve kaynağı [`packs/starter/pack.csv`](../packs/starter/pack.csv) dosyasında ve Starter pack klasörünüzdeki `credits.txt` içinde yazar.
- Öneri sayfalarındaki duvar kağıtları yaratıcılarına aittir ve WindowSeat'e dahil değildir.

## Lisans

WindowSeat'in kodu [Apache 2.0 Lisansı](../LICENSE) ile yayımlanmıştır.
