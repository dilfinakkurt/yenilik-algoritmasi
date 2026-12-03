# Yazılım Mühendisliği için Yenilik Algoritması

**Ruby 3.4 + System 1 Decision Model (TypeSafe Jev) + Altshuller TRIZ**

---

## 1. Proje Hakkında

**Yazılım Mühendisliği için Yenilik Algoritması**, yazılım geliştirme sürecinde karşılaşılan mühendislik problemlerini, bu problemleri çözerken ortaya çıkan teknik çelişkileri ve **Altshuller TRIZ** ilkelerinden uyarlanmış çözüm yöntemlerini analiz eden modüler bir **Ruby 3.4** komut satırı (CLI) uygulamasıdır.

Uygulama, kullanıcının verdiği mühendislik kararlarını gerçek bir **System 1 Decision Model** API'si olan **TypeSafe Jev** (`POST https://api.typesafe.ai/v1/systemone`) tarafından üretilen bağımsız olasılık dağılımlarıyla karşılaştırır, yanıt süresini milisaniye (ms) cinsinden ölçer ve olasılık temelli oyunlaştırılmış bir karne sunar.

---

## 2. Projenin Amacı

Yazılım mühendisliğinde bir kalite niteliğini iyileştirmek çoğu zaman başka bir niteliği olumsuz etkiler:

- **Performans artışı** → Bellek tüketimini artırabilir.
- **Güvenlik artışı** → Kullanıcı deneyimini yavaşlatabilir.
- **Kod tekrarının azaltılması** → Dış kütüphane bağımlılığını artırabilir.
- **AI ile kod üretiminin artması** → Code review darboğazı oluşturabilir.
- **Ölçeklenebilirliğin artırılması** → Sistem karmaşıklığını artırabilir.

Bu proje, söz konusu mühendislik ödünleşimlerini (trade-off) Altshuller'in **çelişki** kavramı çerçevesinde yapılandırır ve kullanıcının sezgisel kararlarını kalibre edilmiş olasılıklar üreten bir **System 1 karar modeli** ile yan yana test etmesini sağlar.

---

## 3. System 1 ve System 2 Farkı

Daniel Kahneman'ın *Thinking, Fast and Slow* kitabında popülerleştirdiği ikili süreç kuramına dayanan ayrım, TypeSafe AI dokümantasyonunda yazılım mimarisi açısından şu şekilde konumlandırılır ([TypeSafe System One Dokümantasyonu](https://docs.typesafe.ai/concepts/system-one), [TypeSafe AI Primer](https://docs.typesafe.ai/introduction/machine-learning-primer)):

| Boyut | System 1 Karar Modeli (Örn: TypeSafe Jev) | System 2 / Generative AI LLM (Örn: Sohbet / Akıl Yürütme Modelleri) |
| :--- | :--- | :--- |
| **Çıktı Sözleşmesi** | Sabit tipli kararlar (`Choice`, `Score`, `Noul`, `Box`), olasılık dağılımı ve güven (`confidence`) skoru | Serbest biçimli metin üretimi (token-by-token autoregressive prose veya kod) |
| **Eğitim Yaklaşımı** | TypeSafe dokümantasyonuna göre **RLCD** (*Reinforcement Learning for Calibrated Decisions*): kalibre edilmiş olasılık ve karar doğruluğu için eğitilir | Genellikle **RLHF** (insan tercihi) veya **RLVR** (doğrulanabilir akıl yürütme adımları) |
| **Yazılım Entegrasyonu** | Doğrudan `if/else`, yönlendirme, eşik kontrolü ve çoklu paralel soru değerlendirmesi | Metin/JSON ayrıştırma (parsing), şema zorlama veya sohbet arayüzü gerektirir |
| **Belirsizlik İfadesi** | Her aday için kalibre edilmiş olasılık (`probabilities`) ve güven skoru döndürür | Metin içinde özgüvenli görünen halüsinasyon riski (RLHF kaynaklı *mode dropping* tartışması) |
| **Kullanım Amacı** | Makineden makineye / yazılıma doğrudan karar sinyali üretme | Açık uçlu metin yazma, kod üretme, açıklama ve çok adımlı akıl yürütme |

---

## 4. Fortune 500 Şirketinde System 1 Karar Modeli Kullanımı: Workday Sana ve TypeSafe Jev Örneği

> **Araştırma Metodolojisi Notu:** Bu bölümde kaynaklardan doğrudan doğrulanan kurumsal olgular, teknik dokümantasyon verileri ve yazarın kendi teknik yorumları birbirinden **açıkça ayrı** tutulmuştur. Kaynaklarda yer almayan hiçbir iddia olgu olarak sunulmamıştır.

### 4.1 Workday Fortune 500 Doğrulaması (Doğrulanmış Olgu)

- **Fortune 500 Listesine Giriş:** *Fortune* dergisinin 5 Haziran 2024 tarihli haberine göre Workday, 7,3 milyar dolarlık geliriyle Fortune 500 listesine ilk kez **490. sıradan** giriş yapmıştır ([Fortune, 5 Haziran 2024](https://fortune.com/2024/06/05/fortune-500-workday-hr-software-company-debut/)).
- **Workday CEO Röportajı (Resmi Blog):** Workday resmi blogunda yayımlanan *Workday Hits a New Milestone: A Conversation With Carl Eschenbach* başlıklı yazıda şirketin Fortune 500 listesine ilk kez girdiği ve o tarihte Fortune 500 şirketlerinin **%60'ından fazlası** tarafından kullanıldığı doğrulanmaktadır ([Workday Blog — Carl Eschenbach](https://blog.workday.com/en-gb/workday-hits-new-milestone-conversation-with-carl-eschenbach.html)).
- **Workday 2025 Global Impact Report:** 31 Ocak 2025 tarihinde sona eren mali yılı kapsayan *Workday 2025 Global Impact Report* ve resmi özet yazısı, Workday'in **11.000'den fazla müşteri** ve **19.000'den fazla çalışan (Workmates)** ile **Fortune 500** ve **S&P 500** bünyesinde yer alan bir şirket olduğunu resmi olarak kayda geçirmektedir ([Workday 2025 Global Impact Report Blog](https://blog.workday.com/en-us/illuminating-progress-inspiring-action-the-workday-2025-global-impact-report.html), [Workday Global Impact Report PDF](https://s21.q4cdn.com/950027458/files/doc_downloads/workday-global-impact-report.pdf)).
- **Güncel Fortune 500 Müşteri Penetrasyonu:** Workday'in 3 Aralık 2026 tarihli resmi basın duyurusunda platformun bugün Fortune 500 şirketlerinin **%65'inden fazlası** tarafından kullanıldığı belirtilmektedir ([Workday Newsroom, 3 Aralık 2026](https://newsroom.workday.com/2026-12-03-Workday-CEO-to-Present-at-Barclays-24th-Annual-Global-Technology-Conference-on-December-10,-2026)).

---

## 5. Sana ve TypeSafe Jev Kullanım Senaryosu (Doğrulanmış Olgu)

### 5.1 Workday'in Sana Ürünü Nedir?

1. **Satın Alma (Eylül–Kasım 2025):** Workday, 16 Eylül 2025 tarihinde kurumsal bilgi, arama, ajanlar ve öğrenme alanında yapay zeka tabanlı platform geliştiren **Sana**'yı satın almak üzere kesin anlaşma imzaladığını duyurmuş ([Workday Newsroom, 16 Eylül 2025](https://en-gb.newsroom.workday.com/2025-09-16-Workday-Signs-Definitive-Agreement-to-Acquire-Sana)), satın alma işlemini **4 Kasım 2025** tarihinde tamamlamıştır ([Workday Investor Relations, 4 Kasım 2025](https://investor.workday.com/news-and-events/press-releases/news-details/2025/Workday-Completes-Acquisition-of-Sana-11-04-2025/default.aspx)).
2. **Ürün Lansmanı (Mart 2026):** 17 Mart 2026'da *Sana from Workday* ürün ailesi (Sana for Workday, Sana Self-Service Agent, Sana Enterprise) duyurulmuştur ([Workday Newsroom, 17 Mart 2026](https://newsroom.workday.com/2026-03-17-Introducing-Sana-from-Workday-Superintelligence-for-Work-That-Finds-Answers,-Takes-Action,-and-Automates-Workflows)).
3. **Yeni Workday Home ve Dinamik Ajan Deneyimi (13 Ekim 2026):** *Workday Rising 2026* etkinliğinde Workday, **Sana**'nın yeni **Workday Home** deneyimi olduğunu duyurmuştur. Sana; İK (HR), finans ve BT (IT) süreçlerinde görevleri, kararları, toplantıları ve ajan aktivitelerini tek bir dinamik deneyimde birleştiren ve çalışanların doğal dil ile verdiği talepler üzerinden yalnızca soru yanıtlamakla kalmayıp doğrudan aksiyon alabilen (izin talebi, masraf onayı, parola sıfırlama vb.) ajan tabanlı arayüzdür ([Workday Investor Relations, 13 Ekim 2026](https://investor.workday.com/news-and-events/press-releases/news-details/2026/Sana-Is-the-New-Workday-Home-A-Dynamic-Agentic-Experience-Built-to-Finish-the-Work-Not-Just-Answer-Questions/default.aspx)).

### 5.2 Sana İçerisinde TypeSafe Jev Kullanımının Doğrulanması

Workday'in 13 Ekim 2026 tarihli resmi basın bülteninde **TypeSafe AI** ve **Jev** kullanımı şu ifadelerle doğrudan doğrulanmaktadır ([Workday Investor Relations, 13 Ekim 2026](https://investor.workday.com/news-and-events/press-releases/news-details/2026/Sana-Is-the-New-Workday-Home-A-Dynamic-Agentic-Experience-Built-to-Finish-the-Work-Not-Just-Answer-Questions/default.aspx)):

> *"Sana also adapts the interface to the task instead of presenting the same static screen for every request. Powered by **Jev**, a cutting-edge new intelligence model from **TypeSafe AI**, the experience comes alive in a way that is dynamic and prevents unnecessary clicks. With Jev, Sana can generate forms, calendars, approval cards, visualizations, and other interactive experiences in real time."*

*The New Stack* tarafından yayımlanan teknik haberde de Workday'in Sana içerisinde kullanıcı arayüzlerini anlık ("on the fly") olarak oluşturmak için TypeSafe'in **Jev** modelini kullandığı ele alınmıştır ([The New Stack](https://thenewstack.io/workday-is-using-typesafes-jev-to-build-user-interfaces-on-the-fly/)).

---

## 6. Jev'in Teknik Rolü ve Arayüz Bileşenlerinin Belirlenmesi

### 6.1 Doğrulanmış İşlev (Kaynaklara Dayalı)

- **Sana'daki Rolü:** Workday'in resmi basın bültenine göre Sana her istekte aynı statik ekranı göstermek yerine arayüzü kullanıcının görevine göre uyarlamaktadır. **Jev** gücüyle Sana; formlar, canlı takvimler/tarih seçiciler, onay kartları ve veri görselleştirmeleri gibi etkileşimli arayüz bileşenlerini gerçek zamanlı olarak sunmaktadır ([Workday Investor Relations, 13 Ekim 2026](https://investor.workday.com/news-and-events/press-releases/news-details/2026/Sana-Is-the-New-Workday-Home-A-Dynamic-Agentic-Experience-Built-to-Finish-the-Work-Not-Just-Answer-Questions/default.aspx)).
  - Örnek 1: Maaş bordrosunu kontrol eden bir çalışana doğrudan tutar ve tarih gösterilir.
  - Örnek 2: Toplantı planlamak veya izin talep etmek isteyen bir çalışana canlı takvim veya tarih seçici sunulur; çalışan onayladığında işlem tamamlanır.
- **TypeSafe Dokümantasyonundaki Teknik Yetenek:** TypeSafe'in resmi dokümantasyonuna göre Jev (`jev-latest` / `jev-1.14.0`), `POST /v1/systemone` uç noktası üzerinden `state` (metin, JSON veya görsel) ve tipli `questions` (`Choice`, `Score`, `Noul`, `Box`) alır; serbest metin üretmek yerine her soru için yapılandırılmış karar, olasılık dağılımı ve güven skoru döndürür ([TypeSafe Quick Start](https://docs.typesafe.ai/introduction/quickstart), [TypeSafe Choice Primitive](https://docs.typesafe.ai/primitives/choice)).

### 6.2 Teknik Değerlendirme (Yazarın Yorumu — Kaynak Dışı Teknik Çıkarım)

> **Kaynak Ayrımı Uyarısı:** Aşağıdaki paragraf Workday'in resmi basın bültenindeki doğrudan bir alıntı değildir; TypeSafe dokümantasyonundaki `Choice` / `Noul` mimarisine dayanarak bu projenin yazarı tarafından yapılan teknik mimari yorumdur.

- **Kullanıcı İhtiyacına Göre Arayüz Seçimi Mekanizması:** Kurumsal bir uygulamada güvenli ve tutarlı kalması gereken UI bileşenleri (onay kartı, takvim, izin formu, maaş özeti) önceden tasarlanmış bileşen kataloglarından seçilir. Sabit seçenek kümesi (`Choice`) ve uygunluk sinyali (`Noul`) üzerinden karar veren bir System 1 modeli, metin tabanlı LLM'den HTML/JSX ürettirmeye kıyasla şema kırılması, bozuk bileşen üretimi veya yetkisiz aksiyon riskini mimari olarak sınırlandırabilir.
- **Neden Sabit Seçenekler Arasından Karar Verme?** Kullanıcı arayüzü bileşenleri, hata yönlendirme sınıfları veya TRIZ çözüm ilkeleri gibi sonlu ve iyi tanımlanmış alanlarda sabit seçenek kümesi (`Choice`) üzerinden kalibre edilmiş olasılık almak, uygulama kodunun deterministik eşiklerle (`if p >= 0.70`) dallanmasını ve belirsiz durumlarda `Diğer / Hiçbiri` veya insan onayına eskalasyon yapmasını kolaylaştırır ([TypeSafe Confidence](https://docs.typesafe.ai/confidence), [Companion Noul Pattern](https://docs.typesafe.ai/patterns/companion-noul)).

---

## 7. Neden Karar Modeli? (Workday Beyanı vs. TypeSafe Verisi vs. Deneysel Kullanım)

1. **Workday'in Resmi Beyanı:** Workday 13 Ekim 2026 tarihli basın bülteninde Jev'i *"TypeSafe AI'dan yeni nesil bir zeka modeli"* olarak tanımlamış; Sana'nın Jev ile *"dinamik, gereksiz tıklamaları önleyen ve gerçek zamanlı etkileşimli deneyimler"* sunduğunu belirtmiştir. **Workday'in resmi basın bülteninde Jev'i "LLM'den daha hızlı olduğu için" seçtiğine dair açık bir karşılaştırma cümlesi doğrulanmamıştır; bu nedenle hız kıyaslaması Workday'in resmi tercih gerekçesi olarak yazılmamıştır.**
2. **TypeSafe AI'ın Kendi Ürün Dokümantasyonu ve Kurumsal Sayfası:** TypeSafe AI, System One modellerini *"yazılım için hızlı ve yapılandırılmış kararlar üreten"* modeller olarak tanımlar ([System One Docs](https://docs.typesafe.ai/concepts/system-one)) ve kurumsal sayfasında kendi müşteri vaka çalışmalarını (Jack & Jill, MotherDuck, Sardine) maliyet/hız açısından raporlar ([TypeSafe Enterprise](https://typesafe.ai/enterprise)).
3. **Gerçek Kullanım ile Deneysel Kullanım Arasındaki Fark:**
   - **Gerçek Üretim Kullanımı (Workday Sana):** Kurumsal İK/Finans/BT verileri, kullanıcı izinleri ve iş süreçleri bağlamında gerçek zamanlı dinamik arayüz bileşenlerini (form, takvim, onay kartı) seçmek ve sunmak amacıyla kullanılır.
   - **Deneysel Kullanım (Bu Ruby CLI Projesi):** Yazılım mühendisliği problemleri ve TRIZ çelişkileri üzerinde **deneysel bir karar karşılaştırma laboratuvarıdır**. Gerçek TypeSafe `/v1/systemone` HTTP API'sini `Choice` primi üzerinden kullanır; ancak kurumsal bir İK/UI orkestratörü değildir. Ayrıca birim/entegrasyon testlerinde ağ bağımsızlığı için stub HTTP yanıtları kullanılır.

---

## 8. Altshuller TRIZ Yaklaşımı

Genrikh Altshuller tarafından geliştirilen **TRIZ** (Yaratıcı Problem Çözme Teorisi), mühendislik sistemlerinde bir parametreyi iyileştirirken başka bir parametrenin kötüleştiği **teknik çelişkileri** ödünleşim (uzlaşma) yerine **40 Yaratıcı İlke** aracılığıyla çözmeyi hedefler.

Bu projede **gerçek Altshuller TRIZ ilkeleri** ile **projeye özel yazılım mühendisliği uyarlamaları** birbirinden açıkça ayrılmıştır (`lib/triz_matrix.rb`):

| Yazılım Çözüm Adayı | Gerçek Altshuller TRIZ İlkesi | Orijinal TRIZ Anlamı | Projeye Özel Yazılım Uyarlaması |
| :--- | :--- | :--- | :--- |
| **Önbellekleme (Caching)** | **İlke #10: Ön Eylem (Prior Action)** | Gerekli nesneyi veya eylemi önceden hazırlayıp kullanıma hazır tutma | Sık kullanılan sorgu/hesaplama sonuçlarını TTL ve tahliye politikalarıyla bellekte hazır tutma |
| **Paralelleştirme (Parallelization)** | **İlke #1: Bölütleme (Segmentation)** | Bir sistemi bağımsız çalışabilen parçalara ayırma | Bağımsız iş yüklerini thread, worker havuzu veya paralel sorgulara bölme |
| **Asenkron kuyruk (Async Queue)** | **İlke #19: Periyodik Eylem (Periodic Action)** | Sürekli eylem yerine darbeli/aralıklı eyleme geçme | Bloklayıcı işleri istek/yanıt döngüsünden çıkarıp arka plan kuyruğunda işleme |
| **Kademeli doğrulama** | **İlke #15: Dinamiklik (Dynamics)** | Sabit süreci koşullara uyum sağlayan aşamalı yapıya çevirme | Risk temelli doğrulama, küçük PR parçaları ve aşamalı CI kapıları |
| **Soyutlama (Abstraction)** | **İlke #2: Çıkarma (Taking Out)** | Sistemden bozucu veya yalnızca gerekli kısmı ayırıp izole etme | Harici bağımlılıkları adaptör/port arayüzleri arkasında izole etme |
| **Modülerleştirme (Modularization)** | **İlke #1: Bölütleme (Segmentation)** | Karmaşık bütünü bakımı kolay modüler parçalara bölme | Yüksek uyumlu, gevşek bağlı modüllerle review kapsamını daraltma |
| **Kaynak optimizasyonu** | **İlke #35: Parametre Değişimi** | Sistemin çalışma parametrelerini daha verimli değerlere ayarlama | Algoritma karmaşıklığı, indeksleme, bağlantı havuzu ve bellek tahsisi ayarı |
| **Yük dengeleme (Load Balancing)** | **İlke #3: Yerel Kalite (Local Quality)** | Her bölümün yerel koşullara en uygun biçimde çalışmasını sağlama | Trafiği sağlık/kapasite metriklerine göre birden fazla düğüme dağıtma |
| **Lazy Loading** | **İlke #25: Öz Hizmet / İhtiyaca Göre Çalışma** | Gereksiz kaynak tüketimini önlemek için yalnızca gerektiğinde devreye alma | Ağır veri ve bileşenleri başlangıçta değil ilk erişimde yükleme |
| **Diğer / Hiçbiri** | *Özel / Kapsam Dışı* | Matris dışı bağlama özgü çözüm | Tanımlı 9 yazılım ilkesinin dışındaki özel müdahaleler |

---

## 9. Yazılım Mühendisliği Çelişki Matrisi

`Yenilik::TrizMatrix` modülü (`lib/triz_matrix.rb`), iyileştirilmek istenen özellik ile ortaya çıkabilecek olumsuz etkiyi eşleştirerek rastgele olmayan, çelişkiye özgü çözüm adayları üretir. Örnek matris hücreleri:

- **Performans / hız ↔ Bellek ve kaynak tüketimi artışı:**
  Önbellekleme, Lazy Loading, Kaynak optimizasyonu, Asenkron kuyruk, Paralelleştirme, Diğer / Hiçbiri.
- **Güvenlik ↔ Kullanıcı deneyiminin yavaşlaması:**
  Kademeli doğrulama, Önbellekleme, Asenkron kuyruk, Soyutlama, Kaynak optimizasyonu, Diğer / Hiçbiri.
- **Kod kalitesi / bakım kolaylığı ↔ Code review ve doğrulama yükü artışı (ör. AI kod üretimi):**
  Kademeli doğrulama, Modülerleştirme, Asenkron kuyruk, Soyutlama, Kaynak optimizasyonu, Diğer / Hiçbiri.
- **Kod kalitesi / bakım kolaylığı ↔ Dış bağımlılık artışı:**
  Soyutlama, Modülerleştirme, Kademeli doğrulama, Kaynak optimizasyonu, Diğer / Hiçbiri.
- **Ölçeklenebilirlik ↔ Sistem karmaşıklığı artışı:**
  Yük dengeleme, Asenkron kuyruk, Modülerleştirme, Paralelleştirme, Önbellekleme, Diğer / Hiçbiri.

---

## 10. Sistem Mimarisi

```text
yenilik-algoritmasi/
├── yenilik.rb                   # CLI giriş noktası
├── .ruby-version                # Ruby 3.4
├── .gitignore                   # Gizli anahtarlar, geçici dosyalar ve loglar hariç
├── AGENTS.md                    # Geliştirici ve ajan kuralları
├── CLAUDE.md                    # AGENTS.md referans dosyası (Windows symlink kısıtı notuyla)
├── README.md                    # Dokümantasyon ve Fortune 500 araştırması
├── lib/
│   ├── cli.rb                   # 4 adımlı etkileşimli Türkçe terminal arayüzü
│   ├── decision_client.rb       # Net::HTTP tabanlı TypeSafe /v1/systemone istemcisi
│   ├── decision_engine.rb       # 3 aşamalı bağımsız karar + fail-closed doğrulama
│   ├── triz_matrix.rb           # Altshuller TRIZ ilkeleri ve yazılım çelişki matrisi
│   ├── scoring.rb               # Olasılık temelli puanlama, 2. tercih ve rozetler
│   ├── scenario_manager.rb      # Çoklu senaryo yönetimi ve oturum özeti
│   └── report.rb                # Renkli ANSI karne ve hız raporu
└── test/
    ├── all_test.rb              # Tüm testleri çalıştıran ana dosya
    ├── test_helper.rb           # Ağsız stub HTTP yardımcıları
    ├── scoring_test.rb          # Karne puanlama, 2. tercih ve Other/None testleri
    ├── triz_matrix_test.rb      # Çelişki matrisi ve ilke ayrımı testleri
    ├── decision_engine_test.rb  # Olasılık doğrulama ve fail-closed hata testleri
    └── scenario_manager_test.rb # Çoklu senaryo ve uçtan uca CLI testi
```

```mermaid
flowchart LR
    CLI["lib/cli.rb (4 Adımlı Türkçe Akış)"] --> TRIZ["lib/triz_matrix.rb (Çelişki Matrisi)"]
    CLI --> Engine["lib/decision_engine.rb (Bağımsız Doğrulama)"]
    Engine --> Client["lib/decision_client.rb (Net::HTTP POST /v1/systemone)"]
    Client --> Jev["TypeSafe Jev API (jev-latest)"]
    CLI --> Scoring["lib/scoring.rb (Olasılık Temelli Puanlama)"]
    CLI --> Manager["lib/scenario_manager.rb (Çoklu Senaryo)"]
    Manager --> Report["lib/report.rb (Oyunlaştırılmış Karne)"]
```

---

## 11. Kullanılan Teknolojiler

- **Dil:** Ruby 3.4 (`ruby 3.4.12` ile doğrulandı)
- **Standart Kütüphane:** `net/http`, `uri`, `json`, `stringio`, `minitest/autorun` (harici gem bağımlılığı yok)
- **Karar Modeli API (Birincil):** TypeSafe System One HTTP API (`POST https://api.typesafe.ai/v1/systemone`, model: `jev-latest`) — Resmi dokümantasyonda Ruby SDK bulunmadığından ([TypeSafe SDKs](https://docs.typesafe.ai/sdk)) standart `Net::HTTP` üzerinden doğrudan entegre edilmiştir.
- **Ücretsiz Alternatif Karar API'si:** Jina AI Zero-Shot Classifier API (`POST https://api.jina.ai/v1/classify`, model: `jina-embeddings-v3`) — Metin/sohbet üreten bir LLM değil, sabit aday listesi (`labels`) üzerinden softmax olasılık dağılımı döndüren diskriminatif sıfır-atış sınıflandırma API'sidir (`https://jina.ai/api-dashboard/key-manager` üzerinden kredi kartı olmadan ücretsiz 10M token alınabilir).
- **Karar Primitifi:** `Choice` (sabit seçenek kümesi, her aday için olasılık, toplam olasılık = 1.0, `Diğer / Hiçbiri` desteği)
- **Metodoloji:** Altshuller TRIZ Çelişki Matrisi

---

## 12. Kurulum

1. Ruby 3.4'ün kurulu olduğunu doğrulayın:
   ```bash
   ruby -v
   ```
2. Proje dizinine geçin (harici gem kurulumu gerekmez):
   ```bash
   cd yenilik-algoritmasi
   ```

---

## 13. API Anahtarı Yapılandırması

API anahtarı **hiçbir zaman** kaynak koduna yazılmaz; `ENV.fetch` ile ortam değişkeninden okunur.

### Seçenek A — TypeSafe Jev (Birincil System One API)

TypeSafe geliştirici konsolundan (`https://console.typesafe.ai/keys`) alacağınız API anahtarını ayarlayın:

**Linux / macOS:**
```bash
export DECISION_API_KEY="ts_live_..."
```

**Windows PowerShell:**
```powershell
$env:DECISION_API_KEY = "ts_live_..."
```

> **Ücretsiz Erişim / Kredi Notu:** TypeSafe Console üzerinde test edildiği kadarıyla yeni organizasyonlar `$0.00` bakiye ile başlamakta ve canlı API anahtarı oluşturabilmek için kredi eklenmesini gerektirmektedir. Ücret ödemeden gerçek bir karar modeli API'si ile çalıştırmak için aşağıdaki **Seçenek B (Jina AI Zero-Shot Classifier)** kullanılabilir.

### Seçenek B — Ücretsiz Alternatif: Jina AI Zero-Shot Classifier (`jina-embeddings-v3`)

TypeSafe üzerinde kredi yüklemeden ücretsiz çalıştırmak için [Jina AI Key Manager](https://jina.ai/api-dashboard/key-manager) üzerinden (kredi kartı gerekmeden 10M ücretsiz token ile) bir anahtar alıp `JINA_API_KEY` olarak ayarlayabilirsiniz (`DECISION_API_KEY` tanımlı değilse istemci otomatik olarak Jina `/v1/classify` ucuna geçer):

**Windows PowerShell:**
```powershell
Remove-Item Env:DECISION_API_KEY -ErrorAction SilentlyContinue
$env:JINA_API_KEY = "jina_..."
ruby yenilik.rb
```

**Linux / macOS:**
```bash
unset DECISION_API_KEY
export JINA_API_KEY="jina_..."
ruby yenilik.rb
```

> İsteğe bağlı değişkenler: `TYPESAFE_API_KEY` (yedek TypeSafe anahtarı), `DECISION_PROVIDER` (`typesafe` veya `jina`), `DECISION_API_URL`, `DECISION_MODEL`, `NO_COLOR=1` (renksiz çıktı).

---

## 14. Çalıştırma

```bash
ruby yenilik.rb
```

Yardım bilgisini görüntülemek için:
```bash
ruby yenilik.rb --help
```

> **Fail-Closed Notu:** `DECISION_API_KEY` ayarlı değilse veya API geçersiz/tutarsız yanıt döndürürse uygulama rastgele tahmin yapmaz; açıklayıcı bir Türkçe hata mesajı göstererek güvenli biçimde durur.

---

## 15. Testleri Çalıştırma

Testler gerçek ağa çıkmaz ve **API anahtarı gerektirmez**; sahte/stub HTTP yanıtları kullanır:

```bash
ruby -Itest test/all_test.rb
```

---

## 16. Örnek Terminal Çıktısı

> **Önemli Şeffaflık Notu:** Aşağıdaki örnek çıktı, canlı bir TypeSafe API anahtarı gerektiren gerçek ağ çağrısı yerine test/örnek senaryo yapısını göstermek üzere biçimlendirilmiştir. Gerçek çalıştırmada olasılıklar ve `ms` süreleri canlı API yanıtından gelir.

```text
========================================================================
  YAZILIM MÜHENDİSLİĞİ İÇİN YENİLİK ALGORİTMASI
  System 1 Decision Model (TypeSafe Jev) + Altshuller TRIZ
========================================================================

>>> SENARYO #1 BAŞLATILIYOR

[ADIM 1 — NİYET / PROBLEM GİRİŞİ]
Nasıl bir yazılım mühendisliği problemi yaşıyorsun?
Örnekler:
  • Uygulamam çok yavaş.
  • Veritabanı sorgularım uzun sürüyor.
  • AI ile çok fazla kod üretiyoruz ama code review yetişmiyor.
  • Güvenlik açıklarını azaltmak istiyorum.
  • Kod bakım maliyetim çok yüksek.

Problemini yaz: Veritabanı sorgularım yoğun trafikte çok yavaşlıyor.

[ADIM 2 — İYİLEŞTİRİLECEK PROBLEM]
  1. Performans / hız
  2. Güvenlik
  3. Bellek ve kaynak kullanımı
  4. Kod kalitesi / bakım kolaylığı
  5. Ölçeklenebilirlik
  6. Diğer / Hiçbiri
Seçimin (1-6): 1
System 1 Decision API (Jev) bağımsız olasılık dağılımı hesaplıyor (sonuç karne adımında açıklanacak)...

[ADIM 3 — ÇELİŞKİ VE TRIZ ÇÖZÜMÜ]
  1. Bellek ve kaynak tüketimi artışı
  2. Kullanıcı deneyiminin yavaşlaması
  ...
Seçimin (1-6): 1

TRIZ Çelişki Matrisi Eşleşmesi: Hız Artışı ↔ Bellek Tüketimi Artışı
Bu çelişkiyi çözmek için matris tarafından önceliklendirilen TRIZ çözüm adayları:
  1. Önbellekleme (Caching) [TRIZ #10: Ön Eylem (Prior Action)]
  2. Lazy Loading [TRIZ #25: Öz Hizmet / İhtiyaca Göre Çalışma]
  3. Kaynak optimizasyonu (Resource Optimization) [TRIZ #35: Parametre Değişimi]
  ...
Çözüm seçimin (1-6): 2

========================================================================
  ADIM 4 — OYUNLAŞTIRILMIŞ KARNE (SENARYO #1)
========================================================================
  ADIM 2 — İYİLEŞTİRİLECEK PROBLEM
    Modelin 1. tercihi : Performans / hız (%70.0)
    Modelin 2. tercihi : Bellek ve kaynak kullanımı (%15.0)
    Senin seçimin      : Performans / hız (Model olasılığı: %70.0)
    Puan etkisi        : +82 — Modelin 1. tercihiyle tam eşleşme!

  ADIM 3A — ÇELİŞKİ / OLUMSUZ ETKİ
    Modelin 1. tercihi : Bellek ve kaynak tüketimi artışı (%68.0)
    Modelin 2. tercihi : Sistem karmaşıklığı artışı (%12.0)
    Senin seçimin      : Bellek ve kaynak tüketimi artışı (Model olasılığı: %68.0)
    Puan etkisi        : +81 — Modelin 1. tercihiyle tam eşleşme!

  ADIM 3B — TRIZ ÇÖZÜMÜ
    Modelin 1. tercihi : Önbellekleme (Caching) (%60.0)
    Modelin 2. tercihi : Lazy Loading (%25.0)
    Senin seçimin      : Lazy Loading (Model olasılığı: %25.0)
    Puan etkisi        : -17 — Modelin 2. tercihini seçtiğin için daha az ceza aldın.
    Altshuller İlkesi  : TRIZ İlke #25: Öz Hizmet / İhtiyaca Göre Çalışma
    Yazılım Uyarlaması : Büyük ilişkileri veya ağır bileşenleri ilk erişimde yükleme.
```

---

## 17. Puanlama Sistemi

Puanlama `Yenilik::Scoring` (`lib/scoring.rb`) modülünde olasılık dağılımına dayalı olarak hesaplanır:

- **Modelin 1. Tercihi ile Eşleşme:**
  $$\text{Puan} = \text{round}(40 + 60 \times p_{\text{kullanıcı}})$$
  (Aralık: `+40` ile `+100` arası; modelin olasılığı arttıkça kazanılan puan artar.)
- **Modelin 2. Tercihi ile Eşleşme (Azaltılmış Ceza):**
  $$\text{Puan} = -\text{round}(10 + 20 \times (p_{1.\text{tercih}} - p_{\text{kullanıcı}}))$$
  (Aralık: `-10` ile `-30` arası; ikinci güçlü tercihi seçmek, uzak bir seçeneğe göre çok daha düşük ceza alır.)
- **İlk İki Tercih Dışında Kalma:**
  $$\text{Puan} = -\text{round}(35 + 45 \times (1 - p_{\text{kullanıcı}}))$$
  (Aralık: `-35` ile `-80` arası.)
- **Rozet ve Seviyeler:** *Altshuller Ustası* (TRIZ Stratejisti — Altın Rozet), *Sistem Analisti* (Dengeli Mühendis — Gümüş Rozet), *Çelişki Avcısı* (Keşifçi — Bronz Rozet), *Deneysel Kaşif* (Alternatif Düşünür).

---

## 18. Model Yanıt Süresi ve Hız Karşılaştırması

- **Canlı Ölçüm Yöntemi:** `lib/decision_client.rb`, her HTTP `POST /v1/systemone` isteğinin başlangıcı ile yanıtın alınması arasındaki duvar saati süresini `Process.clock_gettime(Process::CLOCK_MONOTONIC, :float_millisecond)` ile ölçer. Bu süre hem ağ gidiş-dönüşünü (RTT) hem de TypeSafe Jev çıkarım süresini içerir.
- **Ölçüm Koşulları ve LLM Karşılaştırması:** Bu CLI uygulamasında yalnızca System 1 (`TypeSafe Jev`) uç noktası çağrılmaktadır. Aynı problem üzerinde eşzamanlı bir System 2 / Generative LLM API ölçümü çalıştırılmadığı için karne ve dokümantasyon içinde **varsayımsal veya uydurma LLM milisaniye değeri gösterilmez**.
- **Mimari Fark:** System 1 modeli sabit aday kümesi için tek turda yapılandırılmış olasılık döndürürken, System 2 LLM yanıtı token-token üretir ve ek yapısal ayrıştırma/doğrulama maliyeti gerektirebilir.

---

## 19. Kaynakça

### Workday Fortune 500 ve Kurumsal Raporlar
1. *Fortune* — Workday Debuts on the Fortune 500 (5 Haziran 2024): https://fortune.com/2024/06/05/fortune-500-workday-hr-software-company-debut/
2. Workday Resmi Blog — *Workday Hits a New Milestone: A Conversation With Carl Eschenbach*: https://blog.workday.com/en-gb/workday-hits-new-milestone-conversation-with-carl-eschenbach.html
3. Workday Resmi Blog — *Illuminating Progress, Inspiring Action: The Workday 2025 Global Impact Report*: https://blog.workday.com/en-us/illuminating-progress-inspiring-action-the-workday-2025-global-impact-report.html
4. Workday 2025 Global Impact Report (PDF): https://s21.q4cdn.com/950027458/files/doc_downloads/workday-global-impact-report.pdf
5. Workday Newsroom — Barclays Global Technology Conference Duyurusu (3 Aralık 2026, Fortune 500'ün %65+ kullanımı): https://newsroom.workday.com/2026-12-03-Workday-CEO-to-Present-at-Barclays-24th-Annual-Global-Technology-Conference-on-December-10,-2026

### Workday Sana ve TypeSafe Jev Kullanımı
6. Workday Newsroom — *Workday Signs Definitive Agreement to Acquire Sana* (16 Eylül 2025): https://en-gb.newsroom.workday.com/2025-09-16-Workday-Signs-Definitive-Agreement-to-Acquire-Sana
7. Workday Investor Relations — *Workday Completes Acquisition of Sana* (4 Kasım 2025): https://investor.workday.com/news-and-events/press-releases/news-details/2025/Workday-Completes-Acquisition-of-Sana-11-04-2025/default.aspx
8. Workday Newsroom — *Introducing Sana from Workday* (17 Mart 2026): https://newsroom.workday.com/2026-03-17-Introducing-Sana-from-Workday-Superintelligence-for-Work-That-Finds-Answers,-Takes-Action,-and-Automates-Workflows
9. Workday Investor Relations — *Sana Is the New Workday Home: A Dynamic Agentic Experience Built to Finish the Work, Not Just Answer Questions* (13 Ekim 2026 — Jev kullanımını doğrulayan resmi basın bülteni): https://investor.workday.com/news-and-events/press-releases/news-details/2026/Sana-Is-the-New-Workday-Home-A-Dynamic-Agentic-Experience-Built-to-Finish-the-Work-Not-Just-Answer-Questions/default.aspx
10. *The New Stack* — *Workday is using TypeSafe's Jev to build user interfaces on the fly*: https://thenewstack.io/workday-is-using-typesafes-jev-to-build-user-interfaces-on-the-fly/

### TypeSafe AI ve Jev Resmi Dokümantasyonu
11. TypeSafe AI Resmi Sitesi ve Kurumsal Sayfa: https://typesafe.ai/ | https://typesafe.ai/enterprise | https://typesafe.ai/blog
12. TypeSafe Docs — *Introduction & Quick Start*: https://docs.typesafe.ai/introduction | https://docs.typesafe.ai/introduction/quickstart
13. TypeSafe Docs — *System One*: https://docs.typesafe.ai/concepts/system-one
14. TypeSafe Docs — *Choice Primitive*: https://docs.typesafe.ai/primitives/choice
15. TypeSafe Docs — *Companion Noul Pattern*: https://docs.typesafe.ai/patterns/companion-noul
16. TypeSafe Docs — *Confidence*: https://docs.typesafe.ai/confidence
17. TypeSafe Docs — *AI Primer (RLCD)*: https://docs.typesafe.ai/introduction/machine-learning-primer
18. TypeSafe Docs — *Models & Client SDKs & Errors*: https://docs.typesafe.ai/models | https://docs.typesafe.ai/sdk | https://docs.typesafe.ai/api/errors
19. TypeSafe OpenAPI Spesifikasyonu: https://api.typesafe.ai/openapi.json
20. Jina AI Classifier API (Ücretsiz Zero-Shot Sınıflandırma Alternatifi): https://api.jina.ai/v1/classify | https://jina.ai/api-dashboard/key-manager
