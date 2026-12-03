# frozen_string_literal: true

require File.exist?(File.expand_path("test/test_helper.rb", Dir.pwd)) ? File.expand_path("test/test_helper", Dir.pwd) : File.expand_path("test_helper", __dir__)

class TrizMatrixTest < Minitest::Test
  def test_performance_and_memory_contradiction_returns_targeted_triz_solutions
    entry = Yenilik::TrizMatrix.contradiction_for("performans_hiz", "bellek_tuketimi_artisi")
    solutions = Yenilik::TrizMatrix.solutions_for("performans_hiz", "bellek_tuketimi_artisi")
    ids = solutions.map(&:id)

    assert_includes entry.title, "Hız Artışı"
    assert_includes ids, "onbellekleme"
    assert_includes ids, "lazy_loading"
    assert_includes ids, "kaynak_optimizasyonu"
    assert_equal "diger_hicbiri", ids.last
    refute_includes ids, "soyutlama"
  end

  def test_code_quality_and_review_load_contradiction_prioritizes_validation_and_modularity
    solutions = Yenilik::TrizMatrix.solutions_for("kod_kalitesi", "code_review_yuku_artisi")
    ids = solutions.map(&:id)

    assert_includes ids, "kademeli_dogrulama"
    assert_includes ids, "modulerlestirme"
    assert_includes ids, "asenkron_kuyruk"
    assert_equal "diger_hicbiri", ids.last
  end

  def test_different_contradictions_produce_distinct_solution_sets
    perf_mem = Yenilik::TrizMatrix.solutions_for("performans_hiz", "bellek_tuketimi_artisi").map(&:id)
    sec_ux = Yenilik::TrizMatrix.solutions_for("guvenlik", "kullanici_deneyimi_yavaslamasi").map(&:id)
    scale_complex = Yenilik::TrizMatrix.solutions_for("olceklenebilirlik", "sistem_karmasikligi_artisi").map(&:id)

    refute_equal perf_mem, sec_ux
    refute_equal sec_ux, scale_complex
    assert_equal "yuk_dengeleme", scale_complex.first
  end

  def test_other_none_contradiction_always_includes_diger_hicbiri_and_valid_principles
    solutions = Yenilik::TrizMatrix.solutions_for("diger_hicbiri", "diger_hicbiri")
    assert_equal 10, solutions.length
    assert_equal "diger_hicbiri", solutions.last.id

    non_other = solutions.reject { |s| s.id == "diger_hicbiri" }
    assert non_other.all? { |s| s.triz_number.is_a?(Integer) && !s.software_adaptation.empty? }
  end
end
