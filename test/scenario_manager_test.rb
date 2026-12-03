# frozen_string_literal: true

require File.exist?(File.expand_path("test/test_helper.rb", Dir.pwd)) ? File.expand_path("test/test_helper", Dir.pwd) : File.expand_path("test_helper", __dir__)

class ScenarioManagerTest < Minitest::Test
  include TestHelpers

  def test_multiple_scenarios_preserve_previous_results_via_cli
    client = make_stub_client(
      "improving_problem" => lambda do |parsed, _headers, _endpoint|
        text = parsed.dig("state", "user_problem_description").to_s
        if text.include?("yavaş")
          probs = {
            "performans_hiz" => 0.70, "guvenlik" => 0.05, "bellek_kaynak" => 0.10,
            "kod_kalitesi" => 0.05, "olceklenebilirlik" => 0.08, "diger_hicbiri" => 0.02
          }
          choice = "performans_hiz"
        else
          probs = {
            "performans_hiz" => 0.05, "guvenlik" => 0.05, "bellek_kaynak" => 0.05,
            "kod_kalitesi" => 0.75, "olceklenebilirlik" => 0.05, "diger_hicbiri" => 0.05
          }
          choice = "kod_kalitesi"
        end
        StubHttpResponse.new(code: 200, body: build_choice_payload(question_id: "improving_problem", choice: choice, probabilities: probs))
      end,
      "negative_effect" => lambda do |parsed, _headers, _endpoint|
        imp = parsed.dig("state", "target_to_improve", "id")
        if imp == "performans_hiz"
          probs = {
            "bellek_tuketimi_artisi" => 0.68, "kullanici_deneyimi_yavaslamasi" => 0.07,
            "dis_bagimlilik_artisi" => 0.05, "sistem_karmasikligi_artisi" => 0.12,
            "code_review_yuku_artisi" => 0.05, "diger_hicbiri" => 0.03
          }
          choice = "bellek_tuketimi_artisi"
        else
          probs = {
            "bellek_tuketimi_artisi" => 0.05, "kullanici_deneyimi_yavaslamasi" => 0.05,
            "dis_bagimlilik_artisi" => 0.10, "sistem_karmasikligi_artisi" => 0.10,
            "code_review_yuku_artisi" => 0.65, "diger_hicbiri" => 0.05
          }
          choice = "code_review_yuku_artisi"
        end
        StubHttpResponse.new(code: 200, body: build_choice_payload(question_id: "negative_effect", choice: choice, probabilities: probs))
      end,
      "triz_solution" => lambda do |parsed, _headers, _endpoint|
        keys = parsed.dig("questions", "triz_solution", "criteria").keys
        probs = keys.each_with_object({}) { |k, h| h[k] = 0.0 }
        top = keys.first
        second = keys[1]
        probs[top] = 0.70
        probs[second] = 0.20
        rest = keys[2..] || []
        each_rest = rest.empty? ? 0.0 : (0.10 / rest.length)
        rest.each { |k| probs[k] = each_rest }
        StubHttpResponse.new(code: 200, body: build_choice_payload(question_id: "triz_solution", choice: top, probabilities: probs))
      end
    )

    # Senaryo 1: bos giris testi + "Uygulamam cok yavas" -> 1 (Performans) -> 1 (Bellek) -> 2 (Lazy Loading)
    # Devam: 1 (Yeni senaryo)
    # Senaryo 2: "AI ile kod uretimi ve code review" -> 4 (Kod kalitesi) -> 5 (Code review yuku) -> 1 (Kademeli dogrulama)
    # Devam: 3 (Cikis)
    user_inputs = [
      "",
      "Uygulamam çok yavaş yanıt veriyor.",
      "1",
      "1",
      "2",
      "1",
      "AI ile çok fazla kod üretiyoruz ama code review yetişmiyor.",
      "4",
      "5",
      "1",
      "3"
    ].join("\n") + "\n"

    input = StringIO.new(user_inputs)
    output = StringIO.new
    manager = Yenilik::ScenarioManager.new
    cli = Yenilik::CLI.new(
      input: input,
      output: output,
      engine: Yenilik::DecisionEngine.new(client: client),
      scenario_manager: manager,
      report: Yenilik::Report.new(color: false)
    )

    exit_code = cli.run([])

    assert_equal 0, exit_code
    assert_equal 2, manager.count
    assert_equal "Uygulamam çok yavaş yanıt veriyor.", manager.scenarios[0].problem_text
    assert_equal "AI ile çok fazla kod üretiyoruz ama code review yetişmiyor.", manager.scenarios[1].problem_text

    summary = manager.session_summary
    assert_equal 2, summary.scenario_count
    assert_equal(manager.scenarios[0].evaluation.total_points + manager.scenarios[1].evaluation.total_points, summary.total_points)

    text_out = output.string
    assert_includes text_out, "Boş giriş yapılamaz"
    assert_includes text_out, "SENARYO #1"
    assert_includes text_out, "SENARYO #2"
    assert_includes text_out, "OTURUM SENARYO GEÇMİŞİ ÖZETİ (2 Senaryo)"
  end
end
