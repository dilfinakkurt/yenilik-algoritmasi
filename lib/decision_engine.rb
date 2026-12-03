# frozen_string_literal: true

module Yenilik
  # System 1 Decision API yanitlarini dogrulayan ve 3 karar asamasini yoneten motor.
  #
  # Fail-closed ilkesi uygulanir: gecersiz, eksik veya tutarsiz olasilik dagilimlarinda
  # rastgele secim yapilmaz; InvalidResponseError firlatilir.
  class DecisionEngine
    PROBABILITY_SUM_TOLERANCE = 0.02

    class InvalidResponseError < DecisionClient::Error; end

    DecisionResult = Data.define(
      :stage,
      :model_id,
      :top_choice,
      :second_choice,
      :probabilities,
      :confidence,
      :latency_ms,
      :usage
    )

    def initialize(client: DecisionClient.new)
      @client = client
    end

    # Adim 2: Iyilestirilecek problem siniflandirmasi
    def evaluate_problem(problem_text:, candidates:)
      criteria = build_criteria(candidates)
      state = {
        "stage" => "improving_problem",
        "user_problem_description" => problem_text.to_s.strip
      }
      instructions = "Classify the primary software engineering problem to improve based on the user's description. " \
                     "Choose 'diger_hicbiri' if none of the technical categories apply."

      evaluate_stage(
        stage: :problem,
        state: state,
        question_id: "improving_problem",
        instructions: instructions,
        criteria: criteria,
        candidate_ids: candidates.map(&:id)
      )
    end

    # Adim 3A: Olumsuz etkilenebilecek ozellik / celiski analizi
    def evaluate_contradiction(problem_text:, improving_choice:, candidates:)
      criteria = build_criteria(candidates)
      improving_opt = TrizMatrix.find_problem(improving_choice)
      state = {
        "stage" => "engineering_contradiction",
        "user_problem_description" => problem_text.to_s.strip,
        "target_to_improve" => {
          "id" => improving_choice.to_s,
          "label" => improving_opt&.label || improving_choice.to_s
        }
      }
      instructions = "Given the user's engineering problem and the attribute they plan to improve, " \
                     "which negative side effect or engineering tradeoff is most likely to occur? " \
                     "Choose 'diger_hicbiri' if none of the listed side effects fit."

      evaluate_stage(
        stage: :contradiction,
        state: state,
        question_id: "negative_effect",
        instructions: instructions,
        criteria: criteria,
        candidate_ids: candidates.map(&:id)
      )
    end

    # Adim 3B: TRIZ cozum ilkesi secimi
    def evaluate_triz_solution(problem_text:, improving_choice:, negative_effect:, candidates:)
      criteria = build_criteria(candidates)
      improving_opt = TrizMatrix.find_problem(improving_choice)
      negative_opt = TrizMatrix.find_negative_effect(negative_effect)
      state = {
        "stage" => "triz_solution",
        "user_problem_description" => problem_text.to_s.strip,
        "target_to_improve" => {
          "id" => improving_choice.to_s,
          "label" => improving_opt&.label || improving_choice.to_s
        },
        "likely_negative_effect" => {
          "id" => negative_effect.to_s,
          "label" => negative_opt&.label || negative_effect.to_s
        }
      }
      instructions = "Select the most effective TRIZ-adapted software engineering solution to resolve " \
                     "the contradiction between the target improvement and the negative side effect. " \
                     "Choose 'diger_hicbiri' if none of the candidate solutions fit."

      evaluate_stage(
        stage: :triz_solution,
        state: state,
        question_id: "triz_solution",
        instructions: instructions,
        criteria: criteria,
        candidate_ids: candidates.map(&:id)
      )
    end

    private

    def build_criteria(candidates)
      candidates.each_with_object({}) do |candidate, map|
        map[candidate.id.to_s] = "#{candidate.label}: #{candidate.description}"
      end
    end

    def evaluate_stage(stage:, state:, question_id:, instructions:, criteria:, candidate_ids:)
      response = @client.evaluate_choice(
        state: state,
        question_id: question_id,
        instructions: instructions,
        criteria: criteria
      )

      payload = response.fetch("payload")
      latency_ms = response.fetch("latency_ms")

      validate_and_build_result(
        stage: stage,
        question_id: question_id,
        candidate_ids: candidate_ids,
        payload: payload,
        latency_ms: latency_ms
      )
    end

    def validate_and_build_result(stage:, question_id:, candidate_ids:, payload:, latency_ms:)
      raise InvalidResponseError, "API yanıtı Hash formatında değil." unless payload.is_a?(Hash)

      answers = payload["answers"]
      raise InvalidResponseError, "API yanıtında 'answers' alanı eksik veya geçersiz." unless answers.is_a?(Hash)

      answer = answers[question_id]
      raise InvalidResponseError, "API yanıtında '#{question_id}' cevabı bulunamadı." unless answer.is_a?(Hash)

      unless answer["type"] == "choice"
        raise InvalidResponseError, "Beklenen soru tipi 'choice', gelen: #{answer["type"].inspect}"
      end

      raw_probs = answer["probabilities"]
      unless raw_probs.is_a?(Hash)
        raise InvalidResponseError, "API yanıtında 'probabilities' alanı eksik veya Hash değil."
      end

      validated_probs = validate_probabilities(raw_probs, candidate_ids)
      choice = answer["choice"]

      unless choice.is_a?(String) && candidate_ids.include?(choice)
        raise InvalidResponseError,
              "Modelin seçimi (#{choice.inspect}) geçerli adaylardan biri değil: #{candidate_ids.join(", ")}"
      end

      confidence = validate_confidence(answer["confidence"], validated_probs, candidate_ids.length)
      sorted_probs = sort_probabilities(validated_probs, choice)
      second_choice = determine_second_choice(sorted_probs, choice)

      usage = payload["usage"].is_a?(Hash) ? payload["usage"] : {}
      model_id = payload["model"].is_a?(String) && !payload["model"].empty? ? payload["model"] : @client.model

      DecisionResult.new(
        stage: stage,
        model_id: model_id,
        top_choice: choice,
        second_choice: second_choice,
        probabilities: sorted_probs,
        confidence: confidence,
        latency_ms: latency_ms.to_f,
        usage: usage
      )
    end

    def validate_probabilities(raw_probs, candidate_ids)
      expected_keys = candidate_ids.map(&:to_s)
      actual_keys = raw_probs.keys.map(&:to_s)

      missing = expected_keys - actual_keys
      unless missing.empty?
        raise InvalidResponseError, "API olasılık dağılımında eksik aday(lar) var: #{missing.join(", ")}"
      end

      extra = actual_keys - expected_keys
      unless extra.empty?
        raise InvalidResponseError, "API olasılık dağılımında beklenmeyen aday(lar) var: #{extra.join(", ")}"
      end

      normalized = {}
      expected_keys.each do |key|
        val = raw_probs.fetch(key)
        unless val.is_a?(Numeric) && val.to_f.finite?
          raise InvalidResponseError, "Aday '#{key}' için olasılık değeri geçerli bir sayı değil: #{val.inspect}"
        end

        prob = val.to_f
        if prob.negative? || prob > 1.0
          raise InvalidResponseError, "Aday '#{key}' için olasılık [0, 1] aralığı dışında: #{prob}"
        end

        normalized[key] = prob
      end

      total = normalized.values.sum
      if (total - 1.0).abs > PROBABILITY_SUM_TOLERANCE
        raise InvalidResponseError,
              "Olasılıkların toplamı 1.0 olmalıdır (gelen toplam: #{total.round(4)})."
      end

      normalized
    end

    def validate_confidence(raw_confidence, probabilities, option_count)
      if raw_confidence.nil?
        return compute_choice_confidence(probabilities, option_count)
      end

      unless raw_confidence.is_a?(Numeric) && raw_confidence.to_f.finite?
        raise InvalidResponseError, "API yanıtındaki 'confidence' değeri geçersiz: #{raw_confidence.inspect}"
      end

      conf = raw_confidence.to_f
      if conf.negative? || conf > 1.0
        raise InvalidResponseError, "API yanıtındaki 'confidence' değeri [0, 1] aralığı dışında: #{conf}"
      end

      conf
    end

    def compute_choice_confidence(probabilities, option_count)
      return 1.0 if option_count <= 1

      max_p = probabilities.values.max.to_f
      baseline = 1.0 / option_count
      raw = (max_p - baseline) / (1.0 - baseline)
      raw.clamp(0.0, 1.0).round(4)
    end

    def sort_probabilities(probabilities, top_choice)
      probabilities
        .sort_by { |key, prob| [-prob, key == top_choice ? 0 : 1, key] }
        .to_h
    end

    def determine_second_choice(sorted_probs, top_choice)
      remaining = sorted_probs.reject { |key, _| key == top_choice }
      return nil if remaining.empty?

      remaining.max_by { |_key, prob| prob }&.first
    end
  end
end
