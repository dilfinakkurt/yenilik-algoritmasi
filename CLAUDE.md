# CLAUDE.md — Geliştirici ve Ajan Rehberi

> **Sembolik Bağlantı Notu:** Bu dosyanın `AGENTS.md` dosyasına sembolik bağlantı olması hedeflenmiştir. Ancak Windows ortamında yönetici ayrıcalığı (`SeCreateSymbolicLinkPrivilege`) veya Windows Geliştirici Modu etkin olmadığı için `cmd /c mklink CLAUDE.md AGENTS.md` (*"You do not have sufficient privilege to perform this operation."*) ve `New-Item -ItemType SymbolicLink` (*"Administrator privilege required for this operation."*) komutları yetki hatasıyla başarısız olmuştur. Bu nedenle `CLAUDE.md`, `AGENTS.md` kurallarını birebir yansıtan senkronize referans dosyası olarak oluşturulmuştur. Linux/macOS üzerinde `ln -sf AGENTS.md CLAUDE.md`, Geliştirici Modu açık Windows üzerinde `mklink CLAUDE.md AGENTS.md` ile gerçek sembolik bağlantıya dönüştürülebilir.

---

## Temel Kurallar (`AGENTS.md` Özeti ve Birebir Uyum)

1. **Proje Amacı:** Ruby 3.4 + TypeSafe Jev (System 1 Decision Model) + Altshuller TRIZ çelişki matrisi ile yazılım mühendisliği problemlerini analiz eden, kullanıcı kararlarını gerçek Decision API olasılık dağılımıyla karşılaştıran modüler Türkçe CLI.
2. **Ruby 3.4 ve Standart Kütüphane:** `.ruby-version` değeri `3.4`'tür. Yalnızca Ruby standart kütüphanesi (`net/http`, `uri`, `json`, `minitest/autorun`, `stringio`) kullanılır; gereksiz gem yasaktır.
3. **Kodlama Kuralları:**
   - Monkey patch yasaktır.
   - `method_missing` yasaktır.
   - Hash içinde `Symbol` ve `String` anahtar ayrımına dikkat edilmelidir.
   - `fetch`, `dig` ve `&. ` güvenli gezinme operatörleri kullanılmalıdır.
   - `Enumerable` metotları (`sort_by`, `max_by`, `select`, `map`, `sum`) tercih edilmelidir.
   - Tüm Ruby dosyaları `# frozen_string_literal: true` ile başlamalıdır.
4. **API Güvenliği ve Fail-Closed:**
   - API anahtarı asla kaynak koda veya Git'e yazılmaz; yalnızca `ENV.fetch("DECISION_API_KEY")` (yedek `ENV.fetch("TYPESAFE_API_KEY")`) ile okunur.
   - Geçersiz/eksik API yanıtında rastgele veya sahte seçim yapılmaz; fail-closed hata fırlatılır.
5. **Komutlar:**
   - Uygulama: `ruby yenilik.rb`
   - Testler (API anahtarı gerektirmez): `ruby -Itest test/all_test.rb`

Tam kurallar için [AGENTS.md](AGENTS.md) dosyasına bakın.
