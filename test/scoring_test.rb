# frozen_string_literal: true

require File.exist?(File.expand_path("test/test_helper.rb", Dir.pwd)) ? File.expand_path("test/test_helper", Dir.pwd) : File.expand_path("test_helper", __dir__)

class ScoringTest < Minitest::Test
  def make_result(stage:, top:, second:, probs:, confidence: 0.75, latency_ms: 42.5)
    Yenilik::DecisionEngine::DecisionResult.new(
      stage: stage,
      model_id: "jev-1.14.0",
      top_choice: top,
      second_choice: second,
      probabilities: probs,
      confidence: confidence,
      latency_ms: latency_ms,
      usage: { "input_tokens" => 100, "output_tokens" => 20 }
    )
  end

  def test_first_choice_match_earns_probability_weighted_positive_points
    high_prob = make_result(
      stage: :triz_solution,
      top: "onbellekleme",
      second: "paralellestirme",
      probs: { "onbellekleme" => 0.80, "paralellestirme" => 0.15, "diger_hicbiri" => 0.05 }
    )
    low_prob = make_result(
      stage: :triz_solution,
      top: "onbellekleme",
      second: "paralellestirme",
      probs: { "onbellekleme" => 0.45, "paralellestirme" => 0.40, "diger_hicbiri" => 0.15 }
    )

    score_high = Yenilik::Scoring.score_stage(stage: :triz_solution, user_choice: "onbellekleme", decision_result: high_prob)
    score_low = Yenilik::Scoring.score_stage(stage: :triz_solution, user_choice: "onbellekleme", decision_result: low_prob)

    assert_equal :first_choice, score_high.match_type
    assert_equal 88, score_high.points
    assert_equal 67, score_low.points
    assert_operator score_high.points, :>, score_low.points
  end

  def test_second_choice_receives_smaller_penalty_than_other_choice
    result = make_result(
      stage: :triz_solution,
      top: "onbellekleme",
      second: "paralellestirme",
      probs: { "onbellekleme" => 0.80, "paralellestirme" => 0.15, "lazy_loading" => 0.03, "diger_hicbiri" => 0.02 }
    )

    second_score = Yenilik::Scoring.score_stage(stage: :triz_solution, user_choice: "paralellestirme", decision_result: result)
    third_score = Yenilik::Scoring.score_stage(stage: :triz_solution, user_choice: "lazy_loading", decision_result: result)

    assert_equal :second_choice, second_score.match_type
    assert_equal :other_choice, third_score.match_type
    assert_operator second_score.points, :<, 0
    assert_operator third_score.points, :<, 0
    assert_operator second_score.points, :>, third_score.points
    assert_includes second_score.explanation, "2. tercihini"
  end

  def test_other_none_match_is_scored_like_any_valid_choice
    result = make_result(
      stage: :problem,
      top: "diger_hicbiri",
      second: "kod_kalitesi",
      probs: {
        "diger_hicbiri" => 0.70,
        "kod_kalitesi" => 0.15,
        "performans_hiz" => 0.05,
        "guvenlik" => 0.05,
        "bellek_kaynak" => 0.03,
        "olceklenebilirlik" => 0.02
      }
    )

    score = Yenilik::Scoring.score_stage(stage: :problem, user_choice: "diger_hicbiri", decision_result: result)
    assert_equal :first_choice, score.match_type
    assert_equal "Diğer / Hiçbiri", score.user_choice_label
    assert_equal 82, score.points
  end

  def test_full_scenario_evaluation_builds_profiles_badge_and_latency
    decisions = [
      {
        stage: :problem,
        user_choice: "performans_hiz",
        decision_result: make_result(
          stage: :problem,
          top: "performans_hiz",
          second: "bellek_kaynak",
          probs: { "performans_hiz" => 0.75, "bellek_kaynak" => 0.15, "olceklenebilirlik" => 0.10 },
          latency_ms: 40.0
        )
      },
      {
        stage: :contradiction,
        user_choice: "bellek_tuketimi_artisi",
        decision_result: make_result(
          stage: :contradiction,
          top: "bellek_tuketimi_artisi",
          second: "sistem_karmasikligi_artisi",
          probs: { "bellek_tuketimi_artisi" => 0.80, "sistem_karmasikligi_artisi" => 0.20 },
          latency_ms: 50.0
        )
      },
      {
        stage: :triz_solution,
        user_choice: "lazy_loading",
        decision_result: make_result(
          stage: :triz_solution,
          top: "onbellekleme",
          second: "lazy_loading",
          probs: { "onbellekleme" => 0.60, "lazy_loading" => 0.30, "diger_hicbiri" => 0.10 },
          latency_ms: 60.0
        )
      }
    ]

    evaluation = Yenilik::Scoring.evaluate_scenario(decisions)

    assert_equal 3, evaluation.stage_scores.length
    assert_equal(85 + 88 - 16, evaluation.total_points)
    assert_equal 300, evaluation.max_possible_points
    assert_equal 83.3, evaluation.alignment_pct
    assert_equal "Sistem Analisti", evaluation.success_level
    assert_includes evaluation.badge, "Gümüş Rozet"
    assert_equal 150.0, evaluation.total_latency_ms
    assert_equal 50.0, evaluation.average_latency_ms
    assert_includes evaluation.model_profile, "jev-1.14.0"
    assert_includes evaluation.user_profile, "Kaynak verimliliği"
  end
end
