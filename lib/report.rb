# frozen_string_literal: true

module Yenilik
  # Renkli, duzenli ve oyunlastirilmis terminal karnesi ureticisi.
  class Report
    ANSI = {
      reset: "\e[0m",
      bold: "\e[1m",
      dim: "\e[2m",
      cyan: "\e[36m",
      blue: "\e[34m",
      green: "\e[32m",
      yellow: "\e[33m",
      red: "\e[31m",
      magenta: "\e[35m",
      white: "\e[97m"
    }.freeze

    def initialize(color: nil)
      @color_enabled = if color.nil?
        !ENV.key?("NO_COLOR")
      else
        color
      end
    end

    def render_scorecard(record)
      eval_data = record.evaluation
      lines = []
      lines << ""
      lines << color("========================================================================", :cyan, bold: true)
      lines << color("  ADIM 4 — OYUNLAŞTIRILMIŞ KARNE (SENARYO ##{record.index})", :white, bold: true)
      lines << color("========================================================================", :cyan, bold: true)
      lines << color("Problem Özeti: ", :bold) + record.problem_text
      lines << color("TRIZ Çelişkisi: ", :bold) + record.contradiction_entry.title
      lines << ""

      eval_data.stage_scores.each do |stage|
        lines.concat(render_stage_block(stage, record))
      end

      lines << color("------------------------------------------------------------------------", :cyan)
      lines << color("  GENEL KARNE ÖZETİ", :white, bold: true)
      lines << color("------------------------------------------------------------------------", :cyan)
      lines << format_metric("Toplam Puan", "#{eval_data.total_points} / #{eval_data.max_possible_points}", points_color(eval_data.total_points))
      lines << format_metric("Başarı Seviyesi", eval_data.success_level, :magenta)
      lines << format_metric("Rozet", eval_data.badge, :yellow)
      lines << format_metric("Karar Uyumu", "%#{eval_data.alignment_pct}", :cyan)
      lines << format_metric("Kullanıcı Karar Profili", eval_data.user_profile, :white)
      lines << format_metric("Model Karar Profili", eval_data.model_profile, :blue)
      lines << format_metric("Toplam Model Yanıt Süresi", "#{eval_data.total_latency_ms} ms (Ort: #{eval_data.average_latency_ms} ms/aşama)", :green)
      lines << ""
      lines << color("  HIZ KARŞILAŞTIRMASI VE ÖLÇÜM KOŞULLARI", :yellow, bold: true)
      model_label = eval_data.stage_scores.empty? ? "Decision Model" : record.evaluation.model_profile.split("|").first.to_s.sub("Model:", "").strip
      lines << "  - Karar Modeli (#{model_label}) canlı ölçülen toplam süre: #{eval_data.total_latency_ms} ms " \
               "(3 ayrı Choice isteği, ortalama #{eval_data.average_latency_ms} ms)."
      lines << "  - System 2 (Generative LLM) karşılaştırması: Bu oturumda canlı bir LLM çağrısı " \
               "çalıştırılmadığı için varsayımsal LLM gecikme değeri üretilmemiştir. " \
               "Mimari fark: System 1 tek turda sabit aday olasılıkları döndürürken, System 2 LLM " \
               "token-token serbest metin üretir."
      lines << color("========================================================================", :cyan, bold: true)
      lines.join("\n")
    end

    def render_session_summary(manager)
      summary = manager.session_summary
      lines = []
      lines << ""
      lines << color("========================================================================", :magenta, bold: true)
      lines << color("  OTURUM SENARYO GEÇMİŞİ ÖZETİ (#{summary.scenario_count} Senaryo)", :white, bold: true)
      lines << color("========================================================================", :magenta, bold: true)

      if summary.scenario_count.zero?
        lines << "  Henüz tamamlanmış bir senaryo bulunmuyor."
      else
        manager.scenarios.each do |rec|
          ev = rec.evaluation
          pts_str = format_points(ev.total_points)
          lines << "  ##{rec.index} | #{truncate(rec.problem_text, 34)} | Puan: #{pts_str} | Uyum: %#{ev.alignment_pct} | Süre: #{ev.total_latency_ms} ms | #{ev.badge}"
        end
        lines << color("------------------------------------------------------------------------", :magenta)
        lines << format_metric("Toplam Oturum Puanı", "#{summary.total_points} (Ort: #{summary.average_points})", :green)
        lines << format_metric("Ortalama Karar Uyumu", "%#{summary.average_alignment_pct}", :cyan)
        lines << format_metric("Toplam Model Süresi", "#{summary.total_latency_ms} ms (Ort: #{summary.average_latency_ms} ms/senaryo)", :yellow)
        if summary.best_scenario
          lines << format_metric("En Yüksek Skorlu Senaryo", "##{summary.best_scenario.index} (#{summary.best_scenario.evaluation.total_points} puan)", :magenta)
        end
      end

      lines << color("========================================================================", :magenta, bold: true)
      lines.join("\n")
    end

    def color(text, color_name, bold: false)
      return text.to_s unless @color_enabled

      prefix = +""
      prefix << ANSI[:bold] if bold
      prefix << ANSI.fetch(color_name, "")
      "#{prefix}#{text}#{ANSI[:reset]}"
    end

    private

    def render_stage_block(stage, record)
      lines = []
      lines << color("  #{stage.stage_title}", :yellow, bold: true)
      lines << "    Modelin 1. tercihi : #{stage.top_choice_label} (%#{pct(stage.top_probability)})"
      lines << "    Modelin 2. tercihi : #{stage.second_choice_label} (%#{pct(stage.second_probability)})"
      lines << "    Senin seçimin      : #{stage.user_choice_label} (Model olasılığı: %#{pct(stage.user_probability)})"
      lines << "    Model yanıt süresi : #{stage.latency_ms.round(2)} ms"
      lines << "    Puan etkisi        : #{color(format_points(stage.points), points_color(stage.points), bold: true)} — #{stage.explanation}"

      if stage.stage == :triz_solution
        sol = TrizMatrix.find_solution(record.triz_solution_choice)
        if sol
          triz_tag = sol.triz_number ? "TRIZ İlke ##{sol.triz_number}: #{sol.triz_original_name}" : sol.triz_original_name
          lines << "    Altshuller İlkesi  : #{color(triz_tag, :cyan)} — #{sol.triz_original_concept}"
          lines << "    Yazılım Uyarlaması : #{sol.software_adaptation}"
        end
      end

      lines << ""
      lines
    end

    def format_metric(label, value, color_name)
      "  #{color("#{label}:", :bold)} #{color(value, color_name)}"
    end

    def format_points(points)
      points >= 0 ? "+#{points}" : points.to_s
    end

    def points_color(points)
      if points > 0
        :green
      elsif points >= -30
        :yellow
      else
        :red
      end
    end

    def pct(prob)
      (prob.to_f * 100.0).round(1)
    end

    def truncate(text, max_len)
      return text if text.length <= max_len

      "#{text[0, max_len - 3]}..."
    end
  end
end
