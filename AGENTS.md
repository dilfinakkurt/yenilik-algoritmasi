# AGENTS.md — Geliştirici ve Ajan Rehberi

## 1. Projenin Amacı

**Yazılım Mühendisliği için Yenilik Algoritması**, yazılım geliştirme sürecinde karşılaşılan mühendislik problemlerini, bu problemleri çözerken ortaya çıkan teknik çelişkileri (Altshuller TRIZ yaklaşımıyla uyarlanmış olarak) ve olası çözüm ilkelerini analiz eden bir **Ruby 3.4 CLI** uygulamasıdır.

Uygulama, kullanıcının verdiği kararları **TypeSafe Jev** (`POST https://api.typesafe.ai/v1/systemone`) gerçek **System 1 Decision Model** API'sinden gelen bağımsız olasılık dağılımıyla karşılaştırır ve olasılık temelli oyunlaştırılmış bir karne üretir.

---

## 2. Ruby 3.4 Zorunluluğu ve Ortam

- Proje kökü `.ruby-version` dosyasında `3.4` sürümünü zorunlu kılar.
- Yalnızca Ruby standart kütüphanesi (`net/http`, `uri`, `json`, `minitest/autorun`, `stringio`) kullanılır.
- Gereksiz harici gem kurulumu ve `Gemfile` bağımlılığı eklemek **yasaktır**.

---

## 3. Kodlama Kuralları

Aşağıdaki kurallara kesinlikle uyulmalıdır:

- **Monkey patch yasaktır:** `String`, `Hash`, `Array`, `Integer`, `Object` gibi çekirdek sınıfları yeniden açmayın.
- **`method_missing` yasaktır:** Dinamik metot yakalama yerine açık, tip güvenli arayüzler (`Data.define`, açık metotlar) kullanın.
- **Symbol ve String anahtar ayrımı:** Dış JSON yanıtları `String` anahtarlıdır; iç yapılandırmalar tutarlı anahtar tipleri kullanmalı ve örtük anahtar dönüşümlerine güvenilmemelidir.
- **Güvenli erişim:** `Hash#fetch`, `Hash#dig` ve güvenli gezinme (`&.`) operatörlerini doğru kullanın.
- **Enumerable kullanımı:** `sort_by`, `max_by`, `select`, `map`, `sum`, `each_with_index` gibi standart `Enumerable` metotlarından yararlanın.
- **`nil` kontrolü ve hata yönetimi:** Girdi doğrulama ve API yanıt doğrulamalarında `nil` veya beklenmeyen tipler açıkça reddedilmelidir.
- **Frozen string:** Tüm Ruby dosyalarının ilk satırında `# frozen_string_literal: true` bulunmalıdır.

---

## 4. Modüler Mimari Kuralları

Bütün uygulamayı tek bir dosyada yazmak yasaktır. Sorumluluklar aşağıdaki modüllere ayrılmıştır:

- `yenilik.rb` — Giriş noktası
- `lib/cli.rb` — 4 adımlı Türkçe terminal arayüzü ve kullanıcı girdi akışı
- `lib/decision_client.rb` — `Net::HTTP` tabanlı TypeSafe `/v1/systemone` HTTP istemcisi ve canlı gecikme (ms) ölçümü
- `lib/decision_engine.rb` — 3 aşamalı bağımsız karar çağrısı ve fail-closed olasılık doğrulaması
- `lib/triz_matrix.rb` — Gerçek Altshuller TRIZ ilkeleri ile yazılım uyarlamalarını ayrı tutan çelişki matrisi
- `lib/scoring.rb` — Olasılık temelli puanlama, 2. tercih değerlendirmesi, rozet ve profil hesaplama
- `lib/scenario_manager.rb` — Çoklu senaryo yürütme ve geçmiş koruma
- `lib/report.rb` — Renkli ANSI terminal karnesi ve oturum özeti üreticisi
- `test/` — API anahtarı veya ağ erişimi gerektirmeyen Minitest birim ve entegrasyon testleri

---

## 5. API Güvenlik Kuralları

- **Hiçbir zaman kaynak koduna API anahtarı yazmayın.**
- Anahtar yalnızca `ENV.fetch("DECISION_API_KEY")` (yedek olarak `ENV.fetch("TYPESAFE_API_KEY")`) veya ücretsiz alternatif sağlayıcı (`DECISION_PROVIDER=jina`) için `ENV.fetch("JINA_API_KEY")` üzerinden okunmalıdır.
- `.gitignore` dosyası `.env`, `*.key`, `*.pem` gibi gizli dosyaları dışlamalıdır.
- **Fail-closed davranışı:** Geçersiz API yanıtında (eksik aday, negatif/NaN olasılık, toplam olasılık != 1.0, geçersiz `choice`, HTTP hatası, zaman aşımı veya JSON parse hatası) **asla rastgele ya da sahte karar üretmeyin**; açık hata fırlatıp işlemi durdurun.
- Modelin kararı kullanıcı seçiminden bağımsız tutulmalıdır (kullanıcı seçimi API isteğine ipucu olarak gönderilmez).

---

## 6. Çalıştırma ve Test Komutları

### Uygulamayı Çalıştırma

```bash
export DECISION_API_KEY="your_typesafe_api_key"
ruby yenilik.rb
```

PowerShell (Windows):

```powershell
$env:DECISION_API_KEY = "your_typesafe_api_key"
ruby yenilik.rb
```

### Testleri Çalıştırma (API Anahtarı Gerektirmez)

```bash
ruby -Itest test/all_test.rb
```

- Testler ağa çıkmadan sahte/stub HTTP yanıtlarıyla çalışır ve `DECISION_API_KEY` gerektirmez.
- Tüm değişikliklerden sonra `ruby -Itest test/all_test.rb` çıktısı hatasız (yeşil) olmalıdır.
- `CLAUDE.md` dosyasının `AGENTS.md` dosyasına sembolik bağlantı olması hedeflenmiştir; ancak bu Windows ortamında yönetici ayrıcalığı (`SeCreateSymbolicLinkPrivilege`) veya Geliştirici Modu etkin olmadığı için (`NewItemSymbolicLinkElevationRequired: Administrator privilege required for this operation`) gerçek OS sembolik bağlantısı oluşturulamamış, bunun yerine senkronize referans dosyası olarak `CLAUDE.md` bırakılmıştır. Linux/macOS veya Geliştirici Modu açık Windows ortamında `ln -s AGENTS.md CLAUDE.md` (veya `mklink CLAUDE.md AGENTS.md`) ile gerçek sembolik bağlantıya dönüştürülebilir.
