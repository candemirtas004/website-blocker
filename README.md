# website-blocker

Bilgisayar açılır açılmaz kendiliğinden çalışmaya başlayan, kapatması bilerek zorlaştırılmış bir macOS site engelleyici.

## Ne yapar, nasıl çalışır

- `blocker` komutu engellenecek siteleri bir listeye yazar (`/Library/Application Support/WebsiteBlocker/state.json`).
- Siteler `/etc/hosts` dosyasıyla engellenir: her site `0.0.0.0` ve `::` adresine yönlendirilir. Bu yüzden engel bütün tarayıcılarda ve uygulamalarda geçerlidir.
- `www.`, `m.` ve `mobile.` alt alan adları otomatik eklenir. `https://www.youtube.com/watch?v=...` yazsan bile `youtube.com` olarak kaydedilir.
- Root olarak çalışan bir launchd servisi (`com.websiteblocker.daemon`) açılışta başlar, çökerse yeniden başlar ve her 30 saniyede `/etc/hosts` içindeki kendi bölümünü listeye göre yeniden yazar. Hosts dosyasını elle düzenlersen ya da durum dosyasını silersen birkaç saniye içinde eski hâline döner.
- Hosts dosyasında yalnızca `# >>> website-blocker >>>` ile `# <<< website-blocker <<<` arasındaki bölüme dokunulur. Dosyanın geri kalanı olduğu gibi kalır.

## Kurulum

Gereken tek şey Xcode Command Line Tools (yoksa `xcode-select --install`).

```bash
cd "/Users/candemirtas/projects/random projects/website-blocker"
```

```bash
./scripts/install.sh
```

Script projeyi derler, `blocker` komutunu `/usr/local/bin`'e kopyalar ve servisi kurar. Kurulumda bir kere admin şifresi ister. Site ekleme gibi komutlar da gerektiğinde kendiliğinden `sudo` ile çalışır.

## Komutlar

| Komut | Ne yapar |
|---|---|
| `blocker help` | Komut listesini gösterir (`-h`, `--help` ya da sadece `blocker` de olur) |
| `blocker install` | Servisi kurar ve açılışta başlatır |
| `blocker add <site> ...` | Site ekler, anında geçerli |
| `blocker add --preset <ad>` | Hazır grubu ekler |
| `blocker list` | Engellenen siteleri listeler |
| `blocker presets` | Hazır grupları gösterir |
| `blocker status` | Servis durumu, duraklatma ve bekleyen istek |
| `blocker pause [dk]` | Geçici duraklatma isteği açar (varsayılan 15, en fazla 30 dk) |
| `blocker remove <site>` | Siteyi listeden çıkarma isteği açar |
| `blocker uninstall` | Her şeyi kaldırma isteği açar |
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
- `news` (Haber): news.google.com, hurriyet.com.tr, sozcu.com.tr, milliyet.com.tr, sabah.com.tr, ntv.com.tr, bbc.com, cnn.com
- `forums` (Forum): eksisozluk.com, news.ycombinator.com, donanimhaber.com, technopat.net

## Kapatmak neden zor: pause / remove / uninstall akışı

Site eklemek anında olur. Engeli gevşeten her şey (duraklatmak, site çıkarmak, kaldırmak) üç adımdan geçer. Örnek:

1. **10:00:** `blocker pause 15` çalıştırırsın. Neden duraklattığını yazman istenir (en az 20 karakter). Sebep kısaysa istek açılmaz.
2. **10:00–10:20:** Bekleme süresi. Bu sırada `blocker confirm` "henüz erken" der ve kalan süreyi gösterir. Fikrin değişirse `blocker cancel` ile isteği bedavaya iptal edebilirsin.
3. **10:20–10:35:** Onay penceresi. `blocker confirm` yazdığın sebebi sana tekrar gösterir ve 120 karakterlik rastgele bir metin verir. Metni elle yazman lazım: yapıştırma algılanıp reddedilir, yanlış yazarsan tekrar denersin. Boşluklar önemsiz.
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

- `Sources/BlockerCore`: alan adı temizleme, hosts dosyası, durum ve onay kuralları (test edilen kısım)
- `Sources/blocker`: komut satırı ve servis
- `Tests/BlockerCoreTests`: testler
