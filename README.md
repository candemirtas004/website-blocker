# website-blocker

Açılışta kendiliğinden başlayan, kapatması bilerek zorlaştırılmış bir macOS site engelleyici.

## Nasıl çalışır

- `blocker` komutu siteleri bir listeye yazar.
- Root olarak çalışan bir launchd servisi (`com.websiteblocker.daemon`) açılışta başlar ve her 30 saniyede `/etc/hosts` içindeki kendi bölümünü listeye göre yeniden yazar. Hosts dosyasını elle düzenlersen ya da durum dosyasını silersen geri gelir.
- Site eklemek anında olur. Duraklatmak, site çıkarmak ve kaldırmak üç adımdan geçer:
  1. Neden yaptığını yazarsın (en az 20 karakter).
  2. 20 dakika beklersin.
  3. Sonraki 15 dakika içinde `blocker confirm` ile 120 karakterlik rastgele bir metni elle yazarsın (yapıştırma reddedilir).
- Duraklatma en fazla 30 dakika sürer, sonra engel kendiliğinden geri gelir.

## Kurulum

Gereken tek şey Xcode Command Line Tools (`xcode-select --install`).

```bash
./scripts/install.sh
```

## Kullanım

```bash
blocker add youtube.com instagram.com
blocker add --preset social
blocker presets
blocker list
blocker status
blocker pause 15
blocker remove youtube.com
blocker confirm
blocker cancel
blocker uninstall
```

## Bilinen açıklar

- Chrome/Firefox'ta "Güvenli DNS" (DNS-over-HTTPS) açıksa tarayıcı hosts dosyasını atlayabilir. Kapat: Chrome → Ayarlar → Gizlilik ve güvenlik → Güvenlik → Güvenli DNS kullan.
- Root yetkisi olan biri servisi `launchctl bootout` ile durdurabilir. Amaç imkânsız değil, zahmetli yapmak.

## Geliştirme

```bash
swift build
swift test
```
