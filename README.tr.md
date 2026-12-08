# website-blocker

[English](README.md) · **Türkçe**

Bilgisayar açılır açılmaz kendiliğinden çalışmaya başlayan, kapatması bilerek zorlaştırılmış bir macOS site engelleyici.

English, Türkçe, Deutsch, Español, Français, Português, Italiano ve Русский dillerinde kullanılabilir. Dili ilk kurulumda seçersin.

## Ne yapar, nasıl çalışır

- `blocker` komutu engellenecek siteleri bir listeye yazar (`/Library/Application Support/WebsiteBlocker/state.json`).
- Siteler `/etc/hosts` dosyasıyla engellenir: her site `0.0.0.0` ve `::` adresine yönlendirilir. Bu yüzden engel bütün tarayıcılarda ve uygulamalarda geçerlidir.
- `www.`, `m.` ve `mobile.` alt alan adları otomatik eklenir. `https://www.youtube.com/watch?v=...` yazsan bile `youtube.com` olarak kaydedilir.
- Root olarak çalışan bir launchd servisi (`com.websiteblocker.daemon`) açılışta başlar, çökerse yeniden başlar ve her 30 saniyede `/etc/hosts` içindeki kendi bölümünü listeye göre yeniden yazar. Hosts dosyasını elle düzenlersen ya da durum dosyasını silersen birkaç saniye içinde eski hâline döner.
- Hosts dosyasında yalnızca `# >>> website-blocker >>>` ile `# <<< website-blocker <<<` arasındaki bölüme dokunulur. Dosyanın geri kalanı olduğu gibi kalır.

## Kurulum

### Homebrew

```bash
brew install candemirtas004/tap/website-blocker
```

```bash
sudo blocker install
```

Homebrew sadece `blocker` komutunu PATH'e koyar. `sudo blocker install` dil sorar, servis için binary'yi `/usr/local/bin`'e kopyalar ve servisi açılışta başlayacak şekilde kurar.

Güncellemek için: `brew upgrade website-blocker`, ardından servisin yeni sürümü kullanması için tekrar `sudo blocker install`. Listen ve ayarların korunur. `brew uninstall` engellemeyi kapatmaz; bunun için `blocker uninstall` kullan.

### Kaynaktan

Gereken tek şey Xcode Command Line Tools (yoksa `xcode-select --install`).

```bash
git clone https://github.com/candemirtas004/website-blocker.git
```

```bash
cd website-blocker && ./scripts/install.sh
```

Script projeyi derler, `blocker` komutunu `/usr/local/bin`'e kopyalar, dil sorar ve servisi kurar. Kurulumda bir kere admin şifresi ister. Site ekleme gibi komutlar da gerektiğinde kendiliğinden `sudo` ile çalışır.

Dili sonra değiştirmek için: `blocker language` (ya da `blocker language tr`). Güncellemek için aynı scripti tekrar çalıştır, listen ve ayarların korunur.

## Komutlar

| Komut | Ne yapar |
|---|---|
| `blocker help` | Komut listesini gösterir (`-h`, `-help`, `--help` ya da sadece `blocker` de olur) |
| `blocker --version` | Sürümü gösterir |
| `blocker install` | Servisi kurar ve açılışta başlatır |
| `blocker language [kod]` | Dili değiştirir (`en`, `tr`, `de`, `es`, `fr`, `pt`, `it`, `ru`) |
| `blocker add <site> ...` | Site ekler, anında geçerli |
| `blocker add --preset <ad>` | Hazır grubu ekler |
| `blocker list` | Engellenen siteleri listeler |
| `blocker presets` | Hazır grupları gösterir |
| `blocker status` | Servis durumu, duraklatma, bekleyen istek ve kalan süre |
| `blocker pause [dk]` | Geçici duraklatma isteği açar (varsayılan 15, en fazla 30 dk) |
| `blocker remove <site>` | Siteyi listeden çıkarma isteği açar |
| `blocker uninstall` | Her şeyi kaldırma isteği açar |
| `blocker wait` | Bekleyen isteğin geri sayımını tekrar gösterir |
| `blocker confirm` | Bekleyen isteği onaylar |
| `blocker cancel` | Bekleyen isteği iptal eder (serbest) |

Örnekler:

```bash
blocker add youtube.com instagram.com
```

```bash
blocker add --preset social
```

## Hazır gruplar

Hiçbiri otomatik eklenmez, `blocker add --preset <ad>` ile sen seçersin.

- `social` (Sosyal medya): instagram.com, facebook.com, x.com, twitter.com, tiktok.com, reddit.com, snapchat.com, threads.net, linkedin.com
- `video` (Video): youtube.com, youtu.be, twitch.tv, netflix.com, primevideo.com, disneyplus.com, kick.com
- `news` (Haber): news.google.com, hurriyet.com.tr, sozcu.com.tr, milliyet.com.tr, sabah.com.tr, ntv.com.tr, bbc.com, cnn.com, nytimes.com, theguardian.com
- `forums` (Forum): eksisozluk.com, news.ycombinator.com, donanimhaber.com, technopat.net

## Kapatmak neden zor: pause / remove / uninstall akışı

Site eklemek anında olur. Engeli gevşeten her şey (duraklatmak, site çıkarmak, kaldırmak) üç adımdan geçer. Örnek:

1. **10:00:** `blocker pause 15` çalıştırırsın. Neden duraklattığını yazman istenir (en az 20 karakter). Sebep kısaysa istek açılmaz.
2. **10:00–10:20:** Bekleme süresi. Terminal açık kalır ve her 5 dakikada kalan süreyi yazar (20, 15, 10, 5 dk kaldı). Terminali kapatabilirsin: istek ve süre devam eder, `blocker status` kalan süreyi gösterir, `blocker wait` geri sayımı geri getirir. Fikrin değişirse `blocker cancel` ile isteği bedavaya iptal edebilirsin.
3. **10:20:** Terminal bip sesi çıkarır, süre doldu der ve doğrudan onaya geçer (kapattıysan `blocker confirm` çalıştır). Yazdığın sebebi sana tekrar gösterir ve 40 karakterlik rastgele bir metin verir (küçük harf ve rakam). Metni elle yazman lazım: yapıştırma algılanıp reddedilir. Yanlış tuşa basarsan sadece bip sesi çıkar ve tuş yok sayılır, yani bir hata yüzünden baştan başlaman gerekmez. Boşluk ve büyük/küçük harf önemsiz.
4. **10:35'ten sonra:** Onaylamadıysan istek düşer, baştan başlaman gerekir.

Onaydan sonra:

- `pause`: engel en fazla 30 dk kalkar (varsayılan 15), süre bitince servis kendiliğinden geri koyar.
- `remove`: site listeden çıkar.
- `uninstall`: hosts bölümü, servis, ayarlar ve `blocker` komutu silinir.

Aynı anda yalnızca bir istek açık olabilir.

## Bilinen açıklar

- **Chrome "Güvenli DNS":** Chrome (ve Firefox) DNS-over-HTTPS kullanıyorsa hosts dosyasını atlayabilir. Kapat: Chrome → Ayarlar → Gizlilik ve güvenlik → Güvenlik → "Güvenli DNS kullan" kapalı.
- Root yetkisi olan biri servisi `launchctl bootout` ile durdurabilir. Amaç kapatmayı imkânsız değil, zahmetli yapmak.
- Tarayıcı açık bağlantıları bir süre önbellekte tutabilir. Engel hemen işlemezse sekmeyi kapatıp yeniden aç.

## Geliştirme

```bash
swift build
```

```bash
swift test
```

Kod düzeni:

- `Sources/BlockerCore`: alan adı temizleme, hosts dosyası, durum, onay kuralları ve çeviriler (test edilen kısım)
- `Sources/blocker`: komut satırı ve servis
- `Tests/BlockerCoreTests`: testler
