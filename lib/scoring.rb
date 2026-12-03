# frozen_string_literal: true

module Yenilik
  # Olasilik temelli puanlama, karar uyumu, rozet ve karar profili hesaplama modulu.
  module Scoring
    StageScore = Data.define(
      :stage,
      :stage_title,
      :user_choice,
      :user_choice_label,
      :user_probability,
      :top_choice,
      :top_choice_label,
      :top_probability,
      :second_choice,
      :second_choice_label,
      :second_probability,
      :match_type,
      :points,
      :explanation,
      :latency_ms
    )

    ScenarioEvaluation = Data.define(
      :stage_scores,
      :total_points,
      :max_possible_points,
      :alignment_pct,
      :success_level,
      :badge,
      :user_profile,
      :model_profile,
      :total_latency_ms,
      :average_latency_ms
    )

    STAGE_TITLES = {
      problem: "ADIM 2 — İYİLEŞTİRİLECEK PROBLEM",
      contradiction: "ADIM 3A — ÇELİŞKİ / OLUMSUZ ETKİ",
      triz_solution: "ADIM 3B — TRIZ ÇÖZÜMÜ"
    }.freeze

    MAX_POINTS_PER_STAGE = 100

    module_function

    # Tek bir karar asamasini modelin olasilik dagilimina gore puanlar.
    def score_stage(stage:, user_choice:, decision_result:)
      user_key = user_choice.to_s
      probs = decision_result.probabilities
      top_key = decision_result.top_choice
      second_key = decision_result.second_choice

      user_prob = probs.fetch(user_key, 0.0).to_f
      top_prob = probs.fetch(top_key, 0.0).to_f
      second_prob = second_key ? probs.fetch(second_key, 0.0).to_f : 0.0

      match_type, points, explanation = compute_points_and_reason(
        user_key: user_key,
        top_key: top_key,
        second_key: second_key,
        user_prob: user_prob,
        top_prob: top_prob
      )

      StageScore.new(
        stage: stage,
        stage_title: STAGE_TITLES.fetch(stage, stage.to_s.upcase),
        user_choice: user_key,
        user_choice_label: TrizMatrix.label_for(user_key),
        user_probability: user_prob,
        top_choice: top_key,
        top_choice_label: TrizMatrix.label_for(top_key),
        top_probability: top_prob,
        second_choice: second_key,
        second_choice_label: second_key ? TrizMatrix.label_for(second_key) : "-",
        second_probability: second_prob,
        match_type: match_type,
        points: points,
        explanation: explanation,
        latency_ms: decision_result.latency_ms
      )
    end

    # Uc asamanin tamamini birlestirerek tam senaryo karnesi verisi uretir.
    def evaluate_scenario(stage_decisions)
      stage_scores = stage_decisions.map do |entry|
        score_stage(
          stage: entry.fetch(:stage),
          user_choice: entry.fetch(:user_choice),
          decision_result: entry.fetch(:decision_result)
        )
      end

      total_points = stage_scores.sum(&:points)
      max_possible = stage_scores.length * MAX_POINTS_PER_STAGE
      alignment_pct = compute_alignment_percentage(stage_scores)
      success_level, badge = determine_level_and_badge(total_points, alignment_pct)

      total_latency = stage_scores.sum(&:latency_ms).round(2)
      avg_latency = stage_scores.empty? ? 0.0 : (total_latency / stage_scores.length).round(2)

      ScenarioEvaluation.new(
        stage_scores: stage_scores,
        total_points: total_points,
        max_possible_points: max_possible,
        alignment_pct: alignment_pct,
        success_level: success_level,
        badge: badge,
        user_profile: build_user_profile(stage_scores, alignment_pct),
        model_profile: build_model_profile(stage_decisions),
        total_latency_ms: total_latency,
        average_latency_ms: avg_latency
      )
    end

    def compute_points_and_reason(user_key:, top_key:, second_key:, user_prob:, top_prob:)
      if user_key == top_key
        points = (40.0 + (60.0 * user_prob)).round
        reason = "Modelin 1. tercihiyle tam eşleşme! Olasılık ağırlıklı +#{points} puan kazandın."
        [:first_choice, points, reason]
      elsif second_key && user_key == second_key
        prob_gap = [top_prob - user_prob, 0.0].max
        penalty = (10.0 + (20.0 * prob_gap)).round
        points = -penalty
        reason = "Modelin 2. tercihini seçtiğin için daha az ceza aldın (#{points} puan)."
        [:second_choice, points, reason]
      else
        penalty = (35.0 + (45.0 * (1.0 - user_prob))).round
        points = -penalty
        reason = "Seçimin modelin ilk iki tercihi dışında kaldı (#{points} puan)."
        [:other_choice, points, reason]
      end
    end

    def compute_alignment_percentage(stage_scores)
      return 0.0 if stage_scores.empty?

      ratios = stage_scores.map do |score|
        if score.user_choice == score.top_choice
          100.0
        elsif score.top_probability.positive?
          ((score.user_probability / score.top_probability) * 100.0).clamp(0.0, 100.0)
        else
          0.0
        end
      end

      (ratios.sum / ratios.length).round(1)
    end

    def determine_level_and_badge(total_points, alignment_pct)
      if total_points >= 220 || (total_points >= 150 && alignment_pct >= 85.0)
        ["Altshuller Ustası", "TRIZ Stratejisti (Altın Rozet)"]
      elsif total_points >= 120 || (total_points >= 60 && alignment_pct >= 60.0)
        ["Sistem Analisti", "Dengeli Mühendis (Gümüş Rozet)"]
      elsif total_points >= 20 || (total_points >= 0 && alignment_pct >= 35.0)
        ["Çelişki Avcısı", "Keşifçi (Bronz Rozet)"]
      else
        ["Deneysel Kaşif", "Alternatif Düşünür (Kaşif Rozeti)"]
      end
    end

    def build_user_profile(stage_scores, alignment_pct)
      triz_score = stage_scores.find { |s| s.stage == :triz_solution }
      solution_category = triz_score ? TrizMatrix.find_solution(triz_score.user_choice)&.category : nil

      focus_label = case solution_category
      when :runtime_speed
        "Çalışma zamanı hızı ve paralel işleme odaklı"
      when :decoupling
        "Asenkron ayrıştırma ve akış koruma odaklı"
      when :architecture
        "Mimari sadeleştirme ve modüler sınır odaklı"
      when :efficiency
        "Kaynak verimliliği ve tembel yükleme odaklı"
      when :quality_governance
        "Kademeli doğrulama ve kalite güvence odaklı"
      when :scalability
        "Dağıtık ölçekleme ve yük dengeleme odaklı"
      else
        "Kapsam dışı / özel çözüm arayışı odaklı"
      end

      alignment_style = if alignment_pct >= 75.0
        "System 1 olasılıklarıyla yüksek sezgisel uyum"
      elsif alignment_pct >= 45.0
        "Modelle kısmi uyum ve alternatif mühendislik bakışı"
      else
        "Bağımsız / geleneksel dışı karar eğilimi"
      end

      "#{focus_label}; #{alignment_style}."
    end

    def build_model_profile(stage_decisions)
      return "Model profili oluşturulamadı." if stage_decisions.empty?

      results = stage_decisions.map { |d| d.fetch(:decision_result) }
      model_id = results.first.model_id
      avg_confidence = (results.sum(&:confidence) / results.length).round(2)
      avg_top_prob = (results.sum { |r| r.probabilities.fetch(r.top_choice, 0.0) } / results.length * 100.0).round(1)

      certainty_desc = if avg_confidence >= 0.70
        "Yüksek kesinlikle ayrışmış System 1 kararları"
      elsif avg_confidence >= 0.40
        "Orta düzey kesinlik ve ikincil adaylara dağılmış olasılık"
      else
        "Düşük kesinlik — belirsiz veya çok boyutlu problem bağlamı"
      end

      "Model: #{model_id} | Ort. Güven: #{avg_confidence} | Ort. 1. Tercih Olasılığı: %#{avg_top_prob} (#{certainty_desc})."
    end
  end
end
