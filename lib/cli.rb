# frozen_string_literal: true

[
  __dir__.to_s,
  File.expand_path("lib", Dir.pwd)
].uniq.each do |path|
  $LOAD_PATH.unshift(path) if Dir.exist?(path) && !$LOAD_PATH.include?(path)
end

require "triz_matrix"
require "decision_client"
require "decision_engine"
require "scoring"
require "scenario_manager"
require "report"

module Yenilik
  # Interaktif Turkce CLI uygulamasi (4 Adimli Yenilik Algoritmasi).
  class CLI
    EXAMPLE_PROBLEMS = [
      "Uygulamam çok yavaş.",
      "Veritabanı sorgularım uzun sürüyor.",
      "AI ile çok fazla kod üretiyoruz ama code review yetişmiyor.",
      "Güvenlik açıklarını azaltmak istiyorum.",
      "Kod bakım maliyetim çok yüksek."
    ].freeze

    def initialize(
      input: $stdin,
      output: $stdout,
      engine: DecisionEngine.new,
      scenario_manager: ScenarioManager.new,
      report: Report.new
    )
      @input = input
      @output = output
      @engine = engine
      @scenario_manager = scenario_manager
      @report = report
    end

    def run(argv = ARGV)
      if argv.include?("--help") || argv.include?("-h")
        print_help
        return 0
      end

      print_banner

      loop do
        run_single_scenario
        action = prompt_next_action
        case action
        when :new_scenario
          next
        when :show_history
          @output.puts @report.render_session_summary(@scenario_manager)
          next_after = prompt_after_history
          break if next_after == :exit
        when :exit
          break
        end
      end

      @output.puts @report.render_session_summary(@scenario_manager) unless @scenario_manager.empty?
      @output.puts @report.color("\nGörüşmek üzere! Yenilik Algoritması oturumu sonlandırıldı.", :cyan, bold: true)
      0
    rescue DecisionClient::Error => e
      @output.puts ""
      @output.puts @report.color("[FAIL-CLOSED HATA] Decision API işlemi durduruldu:", :red, bold: true)
      @output.puts @report.color("  #{e.message}", :red)
      @output.puts @report.color("  Rastgele veya sahte bir karar üretilmedi. Lütfen API anahtarınızı ve bağlantıyı kontrol edin.", :yellow)
      1
    rescue Interrupt
      @output.puts @report.color("\nKullanıcı tarafından sonlandırıldı.", :yellow)
      130
    end

    private

    def print_help
      @output.puts <<~HELP
        Yazılım Mühendisliği için Yenilik Algoritması (Ruby #{RUBY_VERSION} + System 1 + Altshuller TRIZ)

        Kullanım:
          ruby yenilik.rb

        Gerekli Ortam Değişkeni (birini seçin):
          DECISION_API_KEY   TypeSafe System One (Jev) API anahtarı (veya TYPESAFE_API_KEY)
          JINA_API_KEY       Ücretsiz alternatif: Jina AI Zero-Shot Classifier API anahtarı

        Opsiyonel Ortam Değişkenleri:
          DECISION_PROVIDER  typesafe | jina (anahtara göre otomatik seçilir)
          DECISION_API_URL   Varsayılan: #{DecisionClient::DEFAULT_ENDPOINT}
          DECISION_MODEL     Varsayılan: #{DecisionClient::DEFAULT_MODEL}
          NO_COLOR           Terminal renklerini kapatır
      HELP
    end

    def print_banner
      @output.puts @report.color("========================================================================", :cyan, bold: true)
      @output.puts @report.color("  YAZILIM MÜHENDİSLİĞİ İÇİN YENİLİK ALGORİTMASI", :white, bold: true)
      @output.puts @report.color("  System 1 Decision Model (TypeSafe Jev) + Altshuller TRIZ", :cyan)
      @output.puts @report.color("========================================================================", :cyan, bold: true)
    end

    def run_single_scenario
      scenario_no = @scenario_manager.count + 1
      @output.puts @report.color("\n>>> SENARYO ##{scenario_no} BAŞLATILIYOR", :magenta, bold: true)

      problem_text = step_1_problem_input
      improving_option, problem_decision = step_2_improving_problem(problem_text)
      negative_option, contradiction_decision, contradiction_entry, triz_option, triz_decision =
        step_3_contradiction_and_triz(problem_text, improving_option)

      stage_decisions = [
        { stage: :problem, user_choice: improving_option.id, decision_result: problem_decision },
        { stage: :contradiction, user_choice: negative_option.id, decision_result: contradiction_decision },
        { stage: :triz_solution, user_choice: triz_option.id, decision_result: triz_decision }
      ]

      evaluation = Scoring.evaluate_scenario(stage_decisions)
      record = @scenario_manager.add_scenario(
        problem_text: problem_text,
        improving_choice: improving_option.id,
        negative_effect: negative_option.id,
        triz_solution_choice: triz_option.id,
        contradiction_entry: contradiction_entry,
        evaluation: evaluation
      )

      @output.puts @report.render_scorecard(record)
    end

    def step_1_problem_input
      @output.puts @report.color("\n[ADIM 1 — NİYET / PROBLEM GİRİŞİ]", :yellow, bold: true)
      @output.puts "Nasıl bir yazılım mühendisliği problemi yaşıyorsun?"
      @output.puts @report.color("Örnekler:", :dim)
      EXAMPLE_PROBLEMS.each { |ex| @output.puts "  • #{ex}" }

      loop do
        @output.print @report.color("\nProblemini yaz: ", :cyan, bold: true)
        line = @input.gets
        raise Interrupt if line.nil?

        cleaned = line.strip
        return cleaned unless cleaned.empty?

        @output.puts @report.color("Boş giriş yapılamaz. Lütfen yaşadığın problemi kısaca açıkla.", :red)
      end
    end

    def step_2_improving_problem(problem_text)
      @output.puts @report.color("\n[ADIM 2 — İYİLEŞTİRİLECEK PROBLEM]", :yellow, bold: true)
      @output.puts "Bu problemde öncelikle hangi alanı iyileştirmek istiyorsun?"

      candidates = TrizMatrix.improving_problems
      selected = prompt_option_selection(candidates)

      @output.puts @report.color("System 1 Decision API (Jev) bağımsız olasılık dağılımı hesaplıyor (sonuç karne adımında açıklanacak)...", :dim)
      model_result = @engine.evaluate_problem(problem_text: problem_text, candidates: candidates)

      [selected, model_result]
    end

    def step_3_contradiction_and_triz(problem_text, improving_option)
      @output.puts @report.color("\n[ADIM 3 — ÇELİŞKİ VE TRIZ ÇÖZÜMÜ]", :yellow, bold: true)
      @output.puts "Bu problemi çözerken hangi özellik olumsuz etkilenebilir?"

      negative_candidates = TrizMatrix.negative_effects
      negative_selected = prompt_option_selection(negative_candidates)

      @output.puts @report.color("System 1 Decision API (Jev) çelişki olasılıklarını bağımsız hesaplıyor...", :dim)
      contradiction_decision = @engine.evaluate_contradiction(
        problem_text: problem_text,
        improving_choice: improving_option.id,
        candidates: negative_candidates
      )

      contradiction_entry = TrizMatrix.contradiction_for(improving_option.id, negative_selected.id)
      solution_candidates = TrizMatrix.solutions_for(improving_option.id, negative_selected.id)

      @output.puts ""
      @output.puts @report.color("TRIZ Çelişki Matrisi Eşleşmesi: #{contradiction_entry.title}", :cyan, bold: true)
      @output.puts "  #{contradiction_entry.explanation}"
      @output.puts "\nBu çelişkiyi çözmek için matris tarafından önceliklendirilen TRIZ çözüm adayları:"

      triz_selected = prompt_solution_selection(solution_candidates)

      @output.puts @report.color("System 1 Decision API (Jev) TRIZ çözüm olasılıklarını bağımsız hesaplıyor...", :dim)
      triz_decision = @engine.evaluate_triz_solution(
        problem_text: problem_text,
        improving_choice: improving_option.id,
        negative_effect: negative_selected.id,
        candidates: solution_candidates
      )

      [negative_selected, contradiction_decision, contradiction_entry, triz_selected, triz_decision]
    end

    def prompt_option_selection(options)
      options.each_with_index do |opt, idx|
        @output.puts "  #{idx + 1}. #{opt.label}"
      end

      loop do
        @output.print @report.color("Seçimin (1-#{options.length}): ", :cyan, bold: true)
        raw = @input.gets
        raise Interrupt if raw.nil?

        idx = parse_choice_index(raw, options.length)
        return options.fetch(idx) if idx

        @output.puts @report.color("Geçersiz seçim. Lütfen 1 ile #{options.length} arasında bir sayı girin.", :red)
      end
    end

    def prompt_solution_selection(solutions)
      solutions.each_with_index do |sol, idx|
        badge = sol.triz_number ? "[TRIZ ##{sol.triz_number}: #{sol.triz_original_name}]" : "[Özel]"
        @output.puts "  #{idx + 1}. #{sol.label} #{@report.color(badge, :dim)}"
      end

      loop do
        @output.print @report.color("Çözüm seçimin (1-#{solutions.length}): ", :cyan, bold: true)
        raw = @input.gets
        raise Interrupt if raw.nil?

        idx = parse_choice_index(raw, solutions.length)
        return solutions.fetch(idx) if idx

        @output.puts @report.color("Geçersiz seçim. Lütfen 1 ile #{solutions.length} arasında bir sayı girin.", :red)
      end
    end

    def parse_choice_index(raw, max_count)
      stripped = raw.strip
      return nil unless stripped.match?(/\A\d+\z/)

      num = stripped.to_i
      return nil unless num.between?(1, max_count)

      num - 1
    end

    def prompt_next_action
      @output.puts "\nNe yapmak istersin?"
      @output.puts "  1. Yeni senaryo başlat (önceki sonuçlar korunur)"
      @output.puts "  2. Tüm senaryo geçmişini görüntüle"
      @output.puts "  3. Çıkış"

      loop do
        @output.print @report.color("Seçimin (1-3): ", :cyan, bold: true)
        raw = @input.gets
        return :exit if raw.nil?

        case raw.strip
        when "1" then return :new_scenario
        when "2" then return :show_history
        when "3" then return :exit
        else
          @output.puts @report.color("Lütfen 1, 2 veya 3 seçin.", :red)
        end
      end
    end

    def prompt_after_history
      @output.puts "\nDevam etmek için:"
      @output.puts "  1. Yeni senaryo başlat"
      @output.puts "  2. Çıkış"

      loop do
        @output.print @report.color("Seçimin (1-2): ", :cyan, bold: true)
        raw = @input.gets
        return :exit if raw.nil?

        case raw.strip
        when "1" then return :new_scenario
        when "2" then return :exit
        else
          @output.puts @report.color("Lütfen 1 veya 2 seçin.", :red)
        end
      end
    end
  end
end
