# frozen_string_literal: true

module Yenilik
  # Birden fazla senaryo calistirmayi ve onceki sonuclari kaybetmeden saklamayi yonetir.
  class ScenarioManager
    ScenarioRecord = Data.define(
      :index,
      :created_at,
      :problem_text,
      :improving_choice,
      :negative_effect,
      :triz_solution_choice,
      :contradiction_entry,
      :evaluation
    )

    SessionSummary = Data.define(
      :scenario_count,
      :total_points,
      :average_points,
      :average_alignment_pct,
      :total_latency_ms,
      :average_latency_ms,
      :best_scenario
    )

    def initialize
      @scenarios = []
    end

    def add_scenario(problem_text:, improving_choice:, negative_effect:, triz_solution_choice:, contradiction_entry:, evaluation:)
      record = ScenarioRecord.new(
        index: @scenarios.length + 1,
        created_at: Time.now,
        problem_text: problem_text.to_s.strip,
        improving_choice: improving_choice.to_s,
        negative_effect: negative_effect.to_s,
        triz_solution_choice: triz_solution_choice.to_s,
        contradiction_entry: contradiction_entry,
        evaluation: evaluation
      )
      @scenarios << record
      record
    end

    def scenarios
      @scenarios.dup.freeze
    end

    def count
      @scenarios.length
    end

    def empty?
      @scenarios.empty?
    end

    def session_summary
      if @scenarios.empty?
        return SessionSummary.new(
          scenario_count: 0,
          total_points: 0,
          average_points: 0.0,
          average_alignment_pct: 0.0,
          total_latency_ms: 0.0,
          average_latency_ms: 0.0,
          best_scenario: nil
        )
      end

      total_pts = @scenarios.sum { |s| s.evaluation.total_points }
      avg_pts = (total_pts.to_f / @scenarios.length).round(1)
      avg_align = (@scenarios.sum { |s| s.evaluation.alignment_pct } / @scenarios.length).round(1)
      total_lat = @scenarios.sum { |s| s.evaluation.total_latency_ms }.round(2)
      avg_lat = (total_lat / @scenarios.length).round(2)
      best = @scenarios.max_by { |s| [s.evaluation.total_points, s.evaluation.alignment_pct] }

      SessionSummary.new(
        scenario_count: @scenarios.length,
        total_points: total_pts,
        average_points: avg_pts,
        average_alignment_pct: avg_align,
        total_latency_ms: total_lat,
        average_latency_ms: avg_lat,
        best_scenario: best
      )
    end
  end
end
