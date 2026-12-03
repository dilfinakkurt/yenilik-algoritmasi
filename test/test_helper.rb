# frozen_string_literal: true

[
  File.expand_path("../lib", __dir__.to_s),
  File.expand_path("lib", Dir.pwd),
  __dir__.to_s,
  File.expand_path("test", Dir.pwd)
].uniq.each do |path|
  $LOAD_PATH.unshift(path) if Dir.exist?(path) && !$LOAD_PATH.include?(path)
end

require "minitest/autorun"
require "json"
require "stringio"

require "triz_matrix"
require "decision_client"
require "decision_engine"
require "scoring"
require "scenario_manager"
require "report"
require "cli"

module TestHelpers
  StubHttpResponse = Data.define(:code, :body)

  def build_choice_payload(question_id:, choice:, probabilities:, confidence: nil, model: "jev-1.14.0")
    answer = {
      "type" => "choice",
      "choice" => choice,
      "probabilities" => probabilities
    }
    answer["confidence"] = confidence unless confidence.nil?

    JSON.generate(
      {
        "model" => model,
        "answers" => {
          question_id => answer
        },
        "usage" => {
          "input_tokens" => 140,
          "output_tokens" => 24
        }
      }
    )
  end

  def make_stub_client(responses_by_question)
    requester = lambda do |endpoint:, headers:, body:|
      parsed = JSON.parse(body)
      question_id = parsed.fetch("questions").keys.first
      responder = responses_by_question.fetch(question_id)
      responder.is_a?(Proc) ? responder.call(parsed, headers, endpoint) : responder
    end

    Yenilik::DecisionClient.new(
      api_key: "test-stub-key",
      http_requester: requester
    )
  end
end
