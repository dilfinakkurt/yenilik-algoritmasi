# frozen_string_literal: true

module Yenilik
  # Altshuller TRIZ muhendislik celiskileri ve yazilim muhendisligi uyarlamasi.
  #
  # Gercek TRIZ ilkeleri (Altshuller'in 40 Yaratici Ilkesi) ile bu projeye ozel
  # yazilim muhendisligi uyarlamalari birbirinden acikca ayrilmistir.
  module TrizMatrix
    Option = Data.define(:id, :label, :description)

    SolutionPrinciple = Data.define(
      :id,
      :label,
      :description,
      :triz_number,
      :triz_original_name,
      :triz_original_concept,
      :software_adaptation,
      :category
    )

    ContradictionEntry = Data.define(
      :improving_id,
      :negative_id,
      :title,
      :explanation,
      :solution_ids
    )

    # Adim 2: Iyilestirilecek problem adaylari
    IMPROVING_PROBLEMS = [
      Option.new(
        id: "performans_hiz",
        label: "Performans / hız",
        description: "Yanıt süresi, gecikme (latency), veritabanı sorgu hızı veya işlem kapasitesini artırma problemi."
      ),
      Option.new(
        id: "guvenlik",
        label: "Güvenlik",
        description: "Kimlik doğrulama, yetkilendirme, veri koruma, güvenlik açıklarını azaltma veya saldırı yüzeyini küçültme problemi."
      ),
      Option.new(
        id: "bellek_kaynak",
        label: "Bellek ve kaynak kullanımı",
        description: "RAM tüketimi, CPU kullanımı, bellek sızıntısı veya altyapı kaynak maliyetini düşürme problemi."
      ),
      Option.new(
        id: "kod_kalitesi",
        label: "Kod kalitesi / bakım kolaylığı",
        description: "Kod tekrarı, yüksek bakım maliyeti, teknik borç, test edilebilirlik veya AI kod üretimi sonrası inceleme darboğazı problemi."
      ),
      Option.new(
        id: "olceklenebilirlik",
        label: "Ölçeklenebilirlik",
        description: "Artan kullanıcı, trafik veya veri hacmi altında sistemin yatay ya da dikey olarak büyüyebilme problemi."
      ),
      Option.new(
        id: "diger_hicbiri",
        label: "Diğer / Hiçbiri",
        description: "Yukarıdaki beş yazılım mühendisliği kategorisinden hiçbirine tam olarak uymayan başka bir problem."
      )
    ].freeze

    # Adim 3A: Iyilestirme sirasinda olumsuz etkilenebilecek ozellikler
    NEGATIVE_EFFECTS = [
      Option.new(
        id: "bellek_tuketimi_artisi",
        label: "Bellek ve kaynak tüketimi artışı",
        description: "Hız veya önbellek artışı nedeniyle RAM, disk ya da hesaplama kaynağı tüketiminin yükselmesi."
      ),
      Option.new(
        id: "kullanici_deneyimi_yavaslamasi",
        label: "Kullanıcı deneyiminin yavaşlaması",
        description: "Ek doğrulama, şifreleme veya güvenlik adımları yüzünden kullanıcı akışının yavaşlaması ya da sürtünme oluşması."
      ),
      Option.new(
        id: "dis_bagimlilik_artisi",
        label: "Dış bağımlılık artışı",
        description: "Kod tekrarını azaltma veya hızlı geliştirme uğruna harici paket, servis veya kütüphane bağımlılığının artması."
      ),
      Option.new(
        id: "sistem_karmasikligi_artisi",
        label: "Sistem karmaşıklığı artışı",
        description: "Dağıtık yapı, çoklu servis veya yeni katmanlar nedeniyle mimari ve operasyonel karmaşıklığın büyümesi."
      ),
      Option.new(
        id: "code_review_yuku_artisi",
        label: "Code review ve doğrulama yükü artışı",
        description: "Hızlı kod üretimi (örneğin AI destekli üretim) veya yoğun değişiklikler sonucu inceleme ve test darboğazı oluşması."
      ),
      Option.new(
        id: "diger_hicbiri",
        label: "Diğer / Hiçbiri",
        description: "Yukarıdaki olumsuz etkilerden hiçbirine uymayan farklı bir yan etki."
      )
    ].freeze

    # Adim 3B: 10 TRIZ cozum adayi (gercek Altshuller ilkeleri + yazilim uyarlamalari ayrik)
    SOLUTIONS = {
      "onbellekleme" => SolutionPrinciple.new(
        id: "onbellekleme",
        label: "Önbellekleme (Caching)",
        description: "Sık erişilen veri veya hesaplama sonuçlarını hızlı katmanda saklayarak tekrar hesaplamayı önleme.",
        triz_number: 10,
        triz_original_name: "Ön Eylem (Prior Action)",
        triz_original_concept: "Gerekli eylemi veya nesneyi önceden hazırlayıp kullanıma hazır konumda tutma.",
        software_adaptation: "Sık kullanılan sorgu sonuçlarını veya hesaplanmış çıktıları bellek içi/dağıtık önbellekte önceden hazır tutma (TTL ve tahliye politikalarıyla).",
        category: :runtime_speed
      ),
      "paralellestirme" => SolutionPrinciple.new(
        id: "paralellestirme",
        label: "Paralelleştirme (Parallelization)",
        description: "Bağımsız iş parçalarını eşzamanlı yürütme birimlerine bölerek toplam tamamlanma süresini kısaltma.",
        triz_number: 1,
        triz_original_name: "Bölütleme (Segmentation)",
        triz_original_concept: "Bir sistemi bağımsız çalışabilen parçalara ayırma veya bölünmüşlüğü artırma.",
        software_adaptation: "İş yükünü bağımsız görevlere bölüp iş parçacıkları, worker havuzları veya paralel sorgularla aynı anda yürütme.",
        category: :runtime_speed
      ),
      "asenkron_kuyruk" => SolutionPrinciple.new(
        id: "asenkron_kuyruk",
        label: "Asenkron kuyruk (Async Queue)",
        description: "Anında yanıt gerektirmeyen işleri mesaj kuyruğuna aktararak ana akışı bekletmeden işleme.",
        triz_number: 19,
        triz_original_name: "Periyodik Eylem (Periodic Action)",
        triz_original_concept: "Sürekli eylem yerine darbeli veya aralıklı eyleme geçme; eylemler arası boşlukları kullanma.",
        software_adaptation: "Ağır veya bloklayıcı işlemleri istek/yanıt döngüsünden çıkarıp arka plan kuyruğunda dalgalar halinde işleme.",
        category: :decoupling
      ),
      "kademeli_dogrulama" => SolutionPrinciple.new(
        id: "kademeli_dogrulama",
        label: "Kademeli doğrulama (Incremental Validation)",
        description: "Değişiklikleri veya güvenlik kontrollerini tek seferde yığmak yerine küçük, otomatik aşamalara bölerek doğrulama.",
        triz_number: 15,
        triz_original_name: "Dinamiklik (Dynamics)",
        triz_original_concept: "Sabit ve katı bir süreci koşullara uyum sağlayan esnek, aşamalı bir yapıya dönüştürme.",
        software_adaptation: "Risk temelli/adaptif kimlik doğrulama, küçük PR parçaları, otomatik CI kapıları ve aşamalı şema/kod doğrulaması uygulama.",
        category: :quality_governance
      ),
      "soyutlama" => SolutionPrinciple.new(
        id: "soyutlama",
        label: "Soyutlama (Abstraction)",
        description: "Ortak davranışları ince arayüzler arkasında toplayarak dış bağımlılıkları ve değişim etkisini izole etme.",
        triz_number: 2,
        triz_original_name: "Çıkarma (Taking Out / Extraction)",
        triz_original_concept: "Sistemden bozucu veya yalnızca gerekli olan parçayı ayırıp izole etme.",
        software_adaptation: "Değişken veya harici bağımlılıkları adaptör/port arayüzleri arkasına izole ederek çekirdek iş mantığını koruma.",
        category: :architecture
      ),
      "modulerlestirme" => SolutionPrinciple.new(
        id: "modulerlestirme",
        label: "Modülerleştirme (Modularization)",
        description: "Büyük ve karmaşık yapıları tek sorumluluklu, sınırları net modüllere ayırma.",
        triz_number: 1,
        triz_original_name: "Bölütleme (Segmentation)",
        triz_original_concept: "Karmaşık bütünü bakımı ve montajı kolay modüler alt parçalara bölme.",
        software_adaptation: "Kodu yüksek uyumlu, gevşek bağlı modüllere bölerek code review kapsamını daraltma ve bakım maliyetini düşürme.",
        category: :architecture
      ),
      "kaynak_optimizasyonu" => SolutionPrinciple.new(
        id: "kaynak_optimizasyonu",
        label: "Kaynak optimizasyonu (Resource Optimization)",
        description: "Veri yapıları, sorgular, indeksler ve bellek tahsisini iyileştirerek aynı işi daha az kaynakla yapma.",
        triz_number: 35,
        triz_original_name: "Parametre Değişimi (Parameter Changes)",
        triz_original_concept: "Fiziksel durumu, yoğunluğu veya çalışma parametrelerini daha verimli değerlere ayarlama.",
        software_adaptation: "Algoritma karmaşıklığını düşürme, bağlantı havuzu/bellek limitlerini ayarlama ve gereksiz tahsisleri azaltma.",
        category: :efficiency
      ),
      "yuk_dengeleme" => SolutionPrinciple.new(
        id: "yuk_dengeleme",
        label: "Yük dengeleme (Load Balancing)",
        description: "Gelen trafiği ve iş yükünü birden fazla düğüme dengeli dağıtarak darboğazları önleme.",
        triz_number: 3,
        triz_original_name: "Yerel Kalite (Local Quality)",
        triz_original_concept: "Tekdüze yük yerine sistemin her bölümünün yerel koşullara en uygun biçimde çalışmasını sağlama.",
        software_adaptation: "İstekleri sağlık ve kapasite metriklerine göre birden fazla örnek arasında yönlendirerek tek nokta yüklenmesini önleme.",
        category: :scalability
      ),
      "lazy_loading" => SolutionPrinciple.new(
        id: "lazy_loading",
        label: "Lazy Loading",
        description: "Veri, modül veya kaynağı başlangıçta değil yalnızca gerçekten ihtiyaç duyulduğu anda yükleme.",
        triz_number: 25,
        triz_original_name: "Öz Hizmet / İhtiyaca Göre Çalışma (Self-Service)",
        triz_original_concept: "Sistemin yalnızca gerekli olduğunda yardımcı kaynakları devreye alıp kaynak israfını önlemesi.",
        software_adaptation: "Büyük ilişkileri, bileşenleri veya ağır bağımlılıkları açılışta yüklemek yerine ilk erişimde tembel (lazy) yükleme.",
        category: :efficiency
      ),
      "diger_hicbiri" => SolutionPrinciple.new(
        id: "diger_hicbiri",
        label: "Diğer / Hiçbiri",
        description: "Listelenen TRIZ yazılım çözümlerinden hiçbirinin bu çelişki için en uygun çözüm olmadığı durum.",
        triz_number: nil,
        triz_original_name: "Özel / Kapsam Dışı",
        triz_original_concept: "Standart matris adayları dışında kalan bağlama özgü çözüm yaklaşımı.",
        software_adaptation: "Mevcut 9 yapılandırılmış çözüm ilkesinin dışında özel mühendislik müdahalesi gereksinimi.",
        category: :other
      )
    }.freeze

    ORDERED_SOLUTION_IDS = %w[
      onbellekleme
      paralellestirme
      asenkron_kuyruk
      kademeli_dogrulama
      soyutlama
      modulerlestirme
      kaynak_optimizasyonu
      yuk_dengeleme
      lazy_loading
      diger_hicbiri
    ].freeze

    # Explicit TRIZ Contradiction Matrix: [improving_id, negative_id] => ContradictionEntry
    CONTRADICTION_PAIRS = {
      %w[performans_hiz bellek_tuketimi_artisi] => ContradictionEntry.new(
        improving_id: "performans_hiz",
        negative_id: "bellek_tuketimi_artisi",
        title: "Hız Artışı ↔ Bellek Tüketimi Artışı",
        explanation: "Yanıt süresini hızlandırmak için sık kullanılan verileri tutmak bellek baskısını artırır; TRIZ bu çelişkiyi ön hazırlık, tembel yükleme ve parametre optimizasyonu ile dengeler.",
        solution_ids: %w[onbellekleme lazy_loading kaynak_optimizasyonu asenkron_kuyruk paralellestirme diger_hicbiri]
      ),
      %w[performans_hiz sistem_karmasikligi_artisi] => ContradictionEntry.new(
        improving_id: "performans_hiz",
        negative_id: "sistem_karmasikligi_artisi",
        title: "Hız Artışı ↔ Sistem Karmaşıklığı Artışı",
        explanation: "Agresif dağıtık optimizasyonlar mimariyi karmaşıklaştırır; tekil ve iyi sınırlandırılmış mekanizmalar karmaşıklığı kontrol altında tutar.",
        solution_ids: %w[kaynak_optimizasyonu onbellekleme lazy_loading asenkron_kuyruk modulerlestirme diger_hicbiri]
      ),
      %w[performans_hiz kullanici_deneyimi_yavaslamasi] => ContradictionEntry.new(
        improving_id: "performans_hiz",
        negative_id: "kullanici_deneyimi_yavaslamasi",
        title: "Arka Plan Hızı ↔ Kullanıcı Deneyimi Sürtünmesi",
        explanation: "Senkron beklemeler yerine asenkron ayrıştırma ve tembel yükleme algılanan gecikmeyi azaltır.",
        solution_ids: %w[asenkron_kuyruk lazy_loading onbellekleme paralellestirme yuk_dengeleme diger_hicbiri]
      ),
      %w[guvenlik kullanici_deneyimi_yavaslamasi] => ContradictionEntry.new(
        improving_id: "guvenlik",
        negative_id: "kullanici_deneyimi_yavaslamasi",
        title: "Güvenlik Artışı ↔ Kullanıcı Deneyimi Yavaşlaması",
        explanation: "Ek doğrulama ve kriptografik kontroller UX'i yavaşlatır; risk bazlı kademeli doğrulama, oturum önbellekleme ve asenkron denetim sürtünmeyi azaltır.",
        solution_ids: %w[kademeli_dogrulama onbellekleme asenkron_kuyruk soyutlama kaynak_optimizasyonu diger_hicbiri]
      ),
      %w[guvenlik sistem_karmasikligi_artisi] => ContradictionEntry.new(
        improving_id: "guvenlik",
        negative_id: "sistem_karmasikligi_artisi",
        title: "Güvenlik Artışı ↔ Sistem Karmaşıklığı Artışı",
        explanation: "Dağınık güvenlik kontrolleri karmaşıklığı artırır; güvenlik sınırlarını izole etmek ve modülerleştirmek yönetimi sadeleştirir.",
        solution_ids: %w[soyutlama modulerlestirme kademeli_dogrulama asenkron_kuyruk diger_hicbiri]
      ),
      %w[guvenlik dis_bagimlilik_artisi] => ContradictionEntry.new(
        improving_id: "guvenlik",
        negative_id: "dis_bagimlilik_artisi",
        title: "Güvenlik Artışı ↔ Dış Bağımlılık Artışı",
        explanation: "Güvenlik için çok sayıda harici kütüphane eklemek tedarik zinciri riskini büyütür; soyutlama ve minimal kaynak optimizasyonu bu etkiyi azaltır.",
        solution_ids: %w[soyutlama kademeli_dogrulama modulerlestirme kaynak_optimizasyonu diger_hicbiri]
      ),
      %w[bellek_kaynak kullanici_deneyimi_yavaslamasi] => ContradictionEntry.new(
        improving_id: "bellek_kaynak",
        negative_id: "kullanici_deneyimi_yavaslamasi",
        title: "Kaynak Tasarrufu ↔ Kullanıcı Deneyimi Yavaşlaması",
        explanation: "Belleği kısmak her şeyi diskten/ağdan okumaya zorlayıp kullanıcıyı bekletebilir; lazy loading ve hedefli önbellekleme denge kurar.",
        solution_ids: %w[lazy_loading kaynak_optimizasyonu onbellekleme asenkron_kuyruk diger_hicbiri]
      ),
      %w[bellek_kaynak sistem_karmasikligi_artisi] => ContradictionEntry.new(
        improving_id: "bellek_kaynak",
        negative_id: "sistem_karmasikligi_artisi",
        title: "Kaynak Tasarrufu ↔ Sistem Karmaşıklığı Artışı",
        explanation: "Aşırı mikro-optimizasyon kod ve sistem karmaşıklığını artırır; temiz modüler sınırlar ve ölçülü kaynak ayarları gerekir.",
        solution_ids: %w[kaynak_optimizasyonu lazy_loading modulerlestirme asenkron_kuyruk diger_hicbiri]
      ),
      %w[kod_kalitesi dis_bagimlilik_artisi] => ContradictionEntry.new(
        improving_id: "kod_kalitesi",
        negative_id: "dis_bagimlilik_artisi",
        title: "Kod Tekrarının Azalması ↔ Dış Bağımlılık Artışı",
        explanation: "Kod tekrarını önlemek için dış kütüphanelere yaslanmak bağımlılık kırılganlığı doğurur; soyutlama ve iç modülerleştirme bağımsızlığı korur.",
        solution_ids: %w[soyutlama modulerlestirme kademeli_dogrulama kaynak_optimizasyonu diger_hicbiri]
      ),
      %w[kod_kalitesi code_review_yuku_artisi] => ContradictionEntry.new(
        improving_id: "kod_kalitesi",
        negative_id: "code_review_yuku_artisi",
        title: "Kod Üretimi / Değişim Hızı ↔ Code Review Yükü",
        explanation: "AI veya yoğun geliştirme ile üretim hızlandığında inceleme darboğazı oluşur; kademeli doğrulama, küçük modüller ve asenkron inceleme kuyruğu yükü dağıtır.",
        solution_ids: %w[kademeli_dogrulama modulerlestirme asenkron_kuyruk soyutlama kaynak_optimizasyonu diger_hicbiri]
      ),
      %w[kod_kalitesi sistem_karmasikligi_artisi] => ContradictionEntry.new(
        improving_id: "kod_kalitesi",
        negative_id: "sistem_karmasikligi_artisi",
        title: "Bakım Kolaylığı ↔ Aşırı Mimari Karmaşıklık",
        explanation: "Aşırı soyutlama katmanları okunabilirliği düşürebilir; dengeli modülerleştirme ve kademeli doğrulama sade sınırlar sağlar.",
        solution_ids: %w[modulerlestirme soyutlama kademeli_dogrulama lazy_loading diger_hicbiri]
      ),
      %w[olceklenebilirlik sistem_karmasikligi_artisi] => ContradictionEntry.new(
        improving_id: "olceklenebilirlik",
        negative_id: "sistem_karmasikligi_artisi",
        title: "Ölçeklenebilirlik ↔ Sistem Karmaşıklığı Artışı",
        explanation: "Sistemi büyütmek dağıtık koordinasyon karmaşıklığı getirir; yük dengeleme, asenkron kuyruk ve net modül sınırları karmaşıklığı yönetilebilir kılar.",
        solution_ids: %w[yuk_dengeleme asenkron_kuyruk modulerlestirme paralellestirme onbellekleme diger_hicbiri]
      ),
      %w[olceklenebilirlik bellek_tuketimi_artisi] => ContradictionEntry.new(
        improving_id: "olceklenebilirlik",
        negative_id: "bellek_tuketimi_artisi",
        title: "Ölçeklenebilirlik ↔ Bellek ve Kaynak Maliyeti Artışı",
        explanation: "Yüksek trafik için kapasite artırmak kaynak tüketimini katlar; yük dengeleme, kaynak optimizasyonu ve lazy loading maliyet etkin büyüme sağlar.",
        solution_ids: %w[yuk_dengeleme kaynak_optimizasyonu lazy_loading onbellekleme asenkron_kuyruk diger_hicbiri]
      ),
      %w[olceklenebilirlik code_review_yuku_artisi] => ContradictionEntry.new(
        improving_id: "olceklenebilirlik",
        negative_id: "code_review_yuku_artisi",
        title: "Ölçeklenebilirlik ↔ Koordinasyon ve İnceleme Yükü",
        explanation: "Büyüyen servislerde değişiklik koordinasyonu zorlaşır; modülerleştirme, soyutlama ve kademeli doğrulama ekipler arası sürtünmeyi azaltır.",
        solution_ids: %w[modulerlestirme kademeli_dogrulama soyutlama asenkron_kuyruk diger_hicbiri]
      )
    }.freeze

    DEFAULT_BY_IMPROVING = {
      "performans_hiz" => %w[onbellekleme paralellestirme asenkron_kuyruk kaynak_optimizasyonu lazy_loading diger_hicbiri],
      "guvenlik" => %w[kademeli_dogrulama soyutlama modulerlestirme asenkron_kuyruk onbellekleme diger_hicbiri],
      "bellek_kaynak" => %w[kaynak_optimizasyonu lazy_loading asenkron_kuyruk modulerlestirme onbellekleme diger_hicbiri],
      "kod_kalitesi" => %w[modulerlestirme soyutlama kademeli_dogrulama asenkron_kuyruk kaynak_optimizasyonu diger_hicbiri],
      "olceklenebilirlik" => %w[yuk_dengeleme asenkron_kuyruk paralellestirme onbellekleme modulerlestirme diger_hicbiri],
      "diger_hicbiri" => ORDERED_SOLUTION_IDS
    }.freeze

    module_function

    def improving_problems
      IMPROVING_PROBLEMS
    end

    def negative_effects
      NEGATIVE_EFFECTS
    end

    def all_solutions
      ORDERED_SOLUTION_IDS.map { |id| SOLUTIONS.fetch(id) }
    end

    def find_problem(id)
      IMPROVING_PROBLEMS.find { |opt| opt.id == id.to_s }
    end

    def find_negative_effect(id)
      NEGATIVE_EFFECTS.find { |opt| opt.id == id.to_s }
    end

    def find_solution(id)
      SOLUTIONS[id.to_s]
    end

    def label_for(id)
      find_problem(id)&.label || find_negative_effect(id)&.label || find_solution(id)&.label || id.to_s
    end

    # Verilen (iyilestirilecek_problem, negatif_etki) cifti icin TRIZ celiski kaydini dondurur.
    def contradiction_for(improving_id, negative_id)
      imp = improving_id.to_s
      neg = negative_id.to_s
      explicit = CONTRADICTION_PAIRS[[imp, neg]]
      return explicit if explicit

      fallback_ids = DEFAULT_BY_IMPROVING.fetch(imp, ORDERED_SOLUTION_IDS)
      imp_label = find_problem(imp)&.label || imp
      neg_label = find_negative_effect(neg)&.label || neg

      ContradictionEntry.new(
        improving_id: imp,
        negative_id: neg,
        title: "#{imp_label} ↔ #{neg_label}",
        explanation: "Seçilen problem ve yan etki çifti için iyileştirilecek alana göre önceliklendirilmiş TRIZ yazılım uyarlama ilkeleri listelenmiştir.",
        solution_ids: fallback_ids
      )
    end

    # Celiski matrisine gore siralanmis/filtrelenmis SolutionPrinciple listesi dondurur.
    def solutions_for(improving_id, negative_id)
      entry = contradiction_for(improving_id, negative_id)
      ids = entry.solution_ids.dup
      ids << "diger_hicbiri" unless ids.include?("diger_hicbiri")
      ids.uniq.map { |id| SOLUTIONS.fetch(id) }
    end
  end
end
