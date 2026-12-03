# frozen_string_literal: true

require File.exist?(File.expand_path("test/test_helper.rb", Dir.pwd)) ? File.expand_path("test/test_helper", Dir.pwd) : File.expand_path("test_helper", __dir__)

class DecisionEngineTest < Minitest::Test
  include TestHelpers

  def test_valid_probability_distribution_and_other_none_option
    candidates = Yenilik::TrizMatrix.improving_problems
    probs = {
      "performans_hiz" => 0.65,
      "guvenlik" => 0.10,
      "bellek_kaynak" => 0.15,
      "kod_kalitesi" => 0.05,
      "olceklenebilirlik" => 0.03,
      "diger_hicbiri" => 0.02
    }
    body = build_choice_payload(
      question_id: "improving_problem",
      choice: "performans_hiz",
      probabilities: probs,
      confidence: 0.58
    )

    client = make_stub_client(
      "improving_problem" => StubHttpResponse.new(code: 200, body: body)
    )
    engine = Yenilik::DecisionEngine.new(client: client)

    result = engine.evaluate_problem(problem_text: "Uygulamam çok yavaş.", candidates: candidates)

    assert_equal "performans_hiz", result.top_choice
    assert_equal "bellek_kaynak", result.second_choice
    assert_equal "jev-1.14.0", result.model_id
    assert_in_delta 1.0, result.probabilities.values.sum, 0.001
    assert_in_delta 0.58, result.confidence, 0.001
    assert_operator result.latency_ms, :>=, 0.0
  end

  def test_other_none_selected_by_model_is_accepted_when_valid
    candidates = Yenilik::TrizMatrix.improving_problems
    probs = {
      "performans_hiz" => 0.05,
      "guvenlik" => 0.05,
      "bellek_kaynak" => 0.05,
      "kod_kalitesi" => 0.05,
      "olceklenebilirlik" => 0.05,
      "diger_hicbiri" => 0.75
    }
    body = build_choice_payload(
      question_id: "improving_problem",
      choice: "diger_hicbiri",
      probabilities: probs,
      confidence: 0.70
    )

    client = make_stub_client("improving_problem" => StubHttpResponse.new(code: 200, body: body))
    engine = Yenilik::DecisionEngine.new(client: client)

    result = engine.evaluate_problem(problem_text: "Ofis kahve makinesi bozuk.", candidates: candidates)
    assert_equal "diger_hicbiri", result.top_choice
    assert_in_delta 0.75, result.probabilities["diger_hicbiri"], 0.001
  end

  def test_fails_closed_when_probability_is_negative
    candidates = Yenilik::TrizMatrix.improving_problems
    probs = {
      "performans_hiz" => 1.05,
      "guvenlik" => -0.05,
      "bellek_kaynak" => 0.0,
      "kod_kalitesi" => 0.0,
      "olceklenebilirlik" => 0.0,
      "diger_hicbiri" => 0.0
    }
    body = build_choice_payload(question_id: "improving_problem", choice: "performans_hiz", probabilities: probs)
    client = make_stub_client("improving_problem" => StubHttpResponse.new(code: 200, body: body))
    engine = Yenilik::DecisionEngine.new(client: client)

    assert_raises(Yenilik::DecisionEngine::InvalidResponseError) do
      engine.evaluate_problem(problem_text: "Yavaşlık", candidates: candidates)
    end
  end

  def test_fails_closed_when_candidate_is_missing_from_probabilities
    candidates = Yenilik::TrizMatrix.improving_problems
    probs = {
      "performans_hiz" => 0.70,
      "guvenlik" => 0.15,
      "bellek_kaynak" => 0.15
    }
    body = build_choice_payload(question_id: "improving_problem", choice: "performans_hiz", probabilities: probs)
    client = make_stub_client("improving_problem" => StubHttpResponse.new(code: 200, body: body))
    engine = Yenilik::DecisionEngine.new(client: client)

    err = assert_raises(Yenilik::DecisionEngine::InvalidResponseError) do
      engine.evaluate_problem(problem_text: "Yavaşlık", candidates: candidates)
    end
    assert_includes err.message, "eksik aday"
  end

  def test_fails_closed_when_probability_sum_is_not_one
    candidates = Yenilik::TrizMatrix.improving_problems
    probs = {
      "performans_hiz" => 0.50,
      "guvenlik" => 0.10,
      "bellek_kaynak" => 0.10,
      "kod_kalitesi" => 0.05,
      "olceklenebilirlik" => 0.05,
      "diger_hicbiri" => 0.05
    }
    body = build_choice_payload(question_id: "improving_problem", choice: "performans_hiz", probabilities: probs)
    client = make_stub_client("improving_problem" => StubHttpResponse.new(code: 200, body: body))
    engine = Yenilik::DecisionEngine.new(client: client)

    err = assert_raises(Yenilik::DecisionEngine::InvalidResponseError) do
      engine.evaluate_problem(problem_text: "Yavaşlık", candidates: candidates)
    end
    assert_includes err.message, "toplamı 1.0"
  end

  def test_fails_closed_when_choice_is_not_a_valid_candidate
    candidates = Yenilik::TrizMatrix.improving_problems
    probs = {
      "performans_hiz" => 0.65,
      "guvenlik" => 0.10,
      "bellek_kaynak" => 0.15,
      "kod_kalitesi" => 0.05,
      "olceklenebilirlik" => 0.03,
      "diger_hicbiri" => 0.02
    }
    body = build_choice_payload(question_id: "improving_problem", choice: "uydurma_secenek", probabilities: probs)
    client = make_stub_client("improving_problem" => StubHttpResponse.new(code: 200, body: body))
    engine = Yenilik::DecisionEngine.new(client: client)

    assert_raises(Yenilik::DecisionEngine::InvalidResponseError) do
      engine.evaluate_problem(problem_text: "Yavaşlık", candidates: candidates)
    end
  end

  def test_fails_closed_on_malformed_json_and_http_errors
    candidates = Yenilik::TrizMatrix.improving_problems

    bad_json_client = make_stub_client(
      "improving_problem" => StubHttpResponse.new(code: 200, body: "{broken json")
    )
    assert_raises(Yenilik::DecisionClient::ParseError) do
      Yenilik::DecisionEngine.new(client: bad_json_client).evaluate_problem(problem_text: "Test", candidates: candidates)
    end

    http_err_client = make_stub_client(
      "improving_problem" => StubHttpResponse.new(
        code: 401,
        body: '{"detail":{"error_type":"authentication_error","message":"Cannot authenticate with the server."}}'
      )
    )
    err = assert_raises(Yenilik::DecisionClient::ApiError) do
      Yenilik::DecisionEngine.new(client: http_err_client).evaluate_problem(problem_text: "Test", candidates: candidates)
    end
    assert_equal 401, err.status_code
    assert_includes err.message, "Cannot authenticate with the server."
  end

  def test_missing_api_key_raises_configuration_error
    original_decision = ENV.delete("DECISION_API_KEY")
    original_typesafe = ENV.delete("TYPESAFE_API_KEY")

    client = Yenilik::DecisionClient.new
    assert_raises(Yenilik::DecisionClient::ConfigurationError) do
      client.evaluate_choice(
        state: "test",
        question_id: "q1",
        instructions: "test",
        criteria: { "a" => "A", "b" => "B" }
      )
    end
  ensure
    ENV["DECISION_API_KEY"] = original_decision if original_decision
    ENV["TYPESAFE_API_KEY"] = original_typesafe if original_typesafe
  end

  def test_fails_closed_when_probabilities_contain_extra_keys_or_non_numeric_values
    candidates = Yenilik::TrizMatrix.improving_problems

    extra_probs = {
      "performans_hiz" => 0.50,
      "guvenlik" => 0.10,
      "bellek_kaynak" => 0.10,
      "kod_kalitesi" => 0.10,
      "olceklenebilirlik" => 0.10,
      "diger_hicbiri" => 0.05,
      "ekstra_aday" => 0.05
    }
    extra_body = build_choice_payload(question_id: "improving_problem", choice: "performans_hiz", probabilities: extra_probs)
    extra_client = make_stub_client("improving_problem" => StubHttpResponse.new(code: 200, body: extra_body))
    assert_raises(Yenilik::DecisionEngine::InvalidResponseError) do
      Yenilik::DecisionEngine.new(client: extra_client).evaluate_problem(problem_text: "Test", candidates: candidates)
    end

    str_probs = {
      "performans_hiz" => "0.65",
      "guvenlik" => 0.10,
      "bellek_kaynak" => 0.15,
      "kod_kalitesi" => 0.05,
      "olceklenebilirlik" => 0.03,
      "diger_hicbiri" => 0.02
    }
    str_body = build_choice_payload(question_id: "improving_problem", choice: "performans_hiz", probabilities: str_probs)
    str_client = make_stub_client("improving_problem" => StubHttpResponse.new(code: 200, body: str_body))
    assert_raises(Yenilik::DecisionEngine::InvalidResponseError) do
      Yenilik::DecisionEngine.new(client: str_client).evaluate_problem(problem_text: "Test", candidates: candidates)
    end
  end

  def test_api_request_does_not_leak_user_choice_to_keep_model_independent
    captured_payload = nil
    candidates = Yenilik::TrizMatrix.improving_problems
    probs = {
      "performans_hiz" => 0.65,
      "guvenlik" => 0.10,
      "bellek_kaynak" => 0.15,
      "kod_kalitesi" => 0.05,
      "olceklenebilirlik" => 0.03,
      "diger_hicbiri" => 0.02
    }

    client = make_stub_client(
      "improving_problem" => lambda do |parsed, headers, _endpoint|
        captured_payload = { parsed: parsed, headers: headers }
        StubHttpResponse.new(
          code: 200,
          body: build_choice_payload(question_id: "improving_problem", choice: "performans_hiz", probabilities: probs)
        )
      end
    )

    Yenilik::DecisionEngine.new(client: client).evaluate_problem(
      problem_text: "Veritabanı sorgularım uzun sürüyor.",
      candidates: candidates
    )

    assert_equal "Bearer test-stub-key", captured_payload[:headers]["Authorization"]
    assert_equal "jev-latest", captured_payload[:parsed]["model"]
    assert_nil captured_payload[:parsed].dig("state", "user_choice")
    assert_equal candidates.map(&:id), captured_payload[:parsed].dig("questions", "improving_problem", "criteria").keys
  end

  def test_jina_zero_shot_classifier_provider_parses_predictions_and_fails_closed
    candidates = Yenilik::TrizMatrix.improving_problems
    labels = candidates.map { |c| "#{c.label}: #{c.description}" }
    captured = nil

    jina_body = JSON.generate(
      {
        "object" => "list",
        "model" => "jina-embeddings-v3",
        "data" => [
          {
            "object" => "classification",
            "index" => 0,
            "prediction" => labels[0],
            "score" => 0.72,
            "predictions" => [
              { "label" => labels[0], "score" => 0.72 },
              { "label" => labels[2], "score" => 0.14 },
              { "label" => labels[4], "score" => 0.06 },
              { "label" => labels[1], "score" => 0.04 },
              { "label" => labels[3], "score" => 0.02 },
              { "label" => labels[5], "score" => 0.02 }
            ]
          }
        ],
        "usage" => { "total_tokens" => 64 }
      }
    )

    client = Yenilik::DecisionClient.new(
      api_key: "jina_test_key",
      provider: "jina",
      http_requester: lambda do |endpoint:, headers:, body:|
        captured = { endpoint: endpoint, headers: headers, body: JSON.parse(body) }
        StubHttpResponse.new(code: 200, body: jina_body)
      end
    )

    result = Yenilik::DecisionEngine.new(client: client).evaluate_problem(
      problem_text: "Uygulamam çok yavaş.",
      candidates: candidates
    )

    assert_equal Yenilik::DecisionClient::JINA_DEFAULT_ENDPOINT, captured[:endpoint]
    assert_equal "jina-embeddings-v3", captured[:body]["model"]
    assert_equal labels, captured[:body]["labels"]
    assert_equal "performans_hiz", result.top_choice
    assert_equal "bellek_kaynak", result.second_choice
    assert_in_delta 1.0, result.probabilities.values.sum, 0.001

    bad_jina_client = Yenilik::DecisionClient.new(
      api_key: "jina_test_key",
      provider: "jina",
      http_requester: lambda do |endpoint:, headers:, body:|
        StubHttpResponse.new(code: 200, body: JSON.generate({ "data" => [{ "prediction" => "unknown", "predictions" => [] }] }))
      end
    )
    assert_raises(Yenilik::DecisionClient::ParseError) do
      Yenilik::DecisionEngine.new(client: bad_jina_client).evaluate_problem(problem_text: "Test", candidates: candidates)
    end
  end
end
