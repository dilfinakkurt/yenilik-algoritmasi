# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

module Yenilik
  # System 1 Decision API HTTP istemcisi.
  #
  # Birincil saglayici: TypeSafe System One (Jev) - POST https://api.typesafe.ai/v1/systemone
  # Ucretsiz alternatif saglayici: Jina AI Zero-Shot Classifier - POST https://api.jina.ai/v1/classify
  #
  # Ruby SDK bulunmadigi icin standart kutuphane Net::HTTP kullanilir.
  # API anahtari yalnizca ortam degiskeninden (ENV.fetch) okunur.
  class DecisionClient
    DEFAULT_ENDPOINT = "https://api.typesafe.ai/v1/systemone"
    DEFAULT_MODEL = "jev-latest"
    JINA_DEFAULT_ENDPOINT = "https://api.jina.ai/v1/classify"
    JINA_DEFAULT_MODEL = "jina-embeddings-v3"
    SUPPORTED_PROVIDERS = %i[typesafe jina].freeze
    DEFAULT_OPEN_TIMEOUT = 15
    DEFAULT_READ_TIMEOUT = 20

    class Error < StandardError; end
    class ConfigurationError < Error; end
    class TimeoutError < Error; end
    class NetworkError < Error; end
    class ApiError < Error
      attr_reader :status_code, :response_body

      def initialize(message, status_code: nil, response_body: nil)
        @status_code = status_code
        @response_body = response_body
        super(message)
      end
    end
    class ParseError < Error; end

    HttpResponse = Data.define(:code, :body, :latency_ms)

    attr_reader :provider, :endpoint, :model

    def initialize(
      api_key: nil,
      provider: ENV["DECISION_PROVIDER"],
      endpoint: ENV["DECISION_API_URL"],
      model: ENV["DECISION_MODEL"],
      open_timeout: DEFAULT_OPEN_TIMEOUT,
      read_timeout: DEFAULT_READ_TIMEOUT,
      http_requester: nil
    )
      @api_key = api_key
      @provider = resolve_provider(provider, api_key)
      @endpoint = resolve_endpoint(endpoint, @provider)
      @model = resolve_model(model, @provider)
      @open_timeout = open_timeout
      @read_timeout = read_timeout
      @http_requester = http_requester
    end

    # Secilen saglayiciya uygun System 1 / Zero-Shot Decision istegi gonderir
    # ve dogrulanmis ortak JSON Hash + latency_ms dondurur.
    def evaluate_choice(state:, question_id:, instructions:, criteria:)
      resolved_key = resolve_api_key

      if @provider == :jina
        evaluate_via_jina(resolved_key, state: state, question_id: question_id, instructions: instructions, criteria: criteria)
      else
        evaluate_via_typesafe(resolved_key, state: state, question_id: question_id, instructions: instructions, criteria: criteria)
      end
    end

    private

    def evaluate_via_typesafe(api_key, state:, question_id:, instructions:, criteria:)
      payload = {
        "model" => @model,
        "state" => state,
        "questions" => {
          question_id.to_s => {
            "type" => "choice",
            "instructions" => instructions,
            "criteria" => criteria
          }
        }
      }

      http_res = perform_request(payload, api_key)
      parsed = parse_json_response(http_res.body)
      {
        "payload" => parsed,
        "latency_ms" => http_res.latency_ms
      }
    end

    def evaluate_via_jina(api_key, state:, question_id:, instructions:, criteria:)
      label_to_id = criteria.each_with_object({}) do |(candidate_id, description), map|
        map[description.to_s] = candidate_id.to_s
      end

      payload = {
        "model" => @model,
        "input" => [{ "text" => format_jina_input(state, instructions) }],
        "labels" => label_to_id.keys
      }

      http_res = perform_request(payload, api_key)
      parsed = parse_json_response(http_res.body)
      normalized = normalize_jina_response(parsed, question_id: question_id.to_s, label_to_id: label_to_id)

      {
        "payload" => normalized,
        "latency_ms" => http_res.latency_ms
      }
    end

    def format_jina_input(state, instructions)
      parts = ["Task: #{instructions}"]
      if state.is_a?(Hash)
        state.each do |key, value|
          formatted_val = value.is_a?(Hash) ? (value["label"] || value.values.join(" - ")) : value.to_s
          parts << "#{key}: #{formatted_val}"
        end
      else
        parts << state.to_s
      end
      parts.join("\n")
    end

    def normalize_jina_response(parsed, question_id:, label_to_id:)
      data = parsed["data"]
      unless data.is_a?(Array) && data.first.is_a?(Hash)
        raise ParseError, "Jina Classifier yanıtında 'data' dizisi eksik veya geçersiz."
      end

      item = data.first
      probs_by_id = extract_jina_probabilities(item, label_to_id)
      prediction_label = item["prediction"]

      unless prediction_label.is_a?(String) && label_to_id.key?(prediction_label)
        raise ParseError, "Jina Classifier yanıtındaki 'prediction' değeri geçerli adaylardan biri değil."
      end

      {
        "model" => parsed["model"].is_a?(String) && !parsed["model"].empty? ? parsed["model"] : @model,
        "answers" => {
          question_id => {
            "type" => "choice",
            "choice" => label_to_id.fetch(prediction_label),
            "probabilities" => probs_by_id
          }
        },
        "usage" => parsed["usage"].is_a?(Hash) ? parsed["usage"] : {}
      }
    end

    def extract_jina_probabilities(item, label_to_id)
      probs_by_id = {}

      if item["predictions"].is_a?(Array)
        item["predictions"].each do |entry|
          next unless entry.is_a?(Hash)

          label = entry["label"]
          score = entry["score"]
          candidate_id = label_to_id[label]
          next unless candidate_id

          probs_by_id[candidate_id] = score
        end
      elsif item["scores"].is_a?(Hash)
        item["scores"].each do |label, score|
          candidate_id = label_to_id[label]
          next unless candidate_id

          probs_by_id[candidate_id] = score
        end
      else
        raise ParseError, "Jina Classifier yanıtında 'predictions' veya 'scores' alanı bulunamadı."
      end

      probs_by_id
    end

    def resolve_provider(explicit_provider, api_key)
      if explicit_provider && !explicit_provider.to_s.strip.empty?
        sym = explicit_provider.to_s.strip.downcase.to_sym
        unless SUPPORTED_PROVIDERS.include?(sym)
          raise ConfigurationError,
                "Desteklenmeyen DECISION_PROVIDER: #{explicit_provider.inspect}. " \
                "Geçerli değerler: #{SUPPORTED_PROVIDERS.join(", ")}"
        end
        return sym
      end

      has_explicit_key = api_key && !api_key.to_s.strip.empty?
      has_typesafe_env = ENV.fetch("DECISION_API_KEY", "").strip != "" || ENV.fetch("TYPESAFE_API_KEY", "").strip != ""
      has_jina_env = ENV.fetch("JINA_API_KEY", "").strip != ""

      return :jina if !has_explicit_key && !has_typesafe_env && has_jina_env

      :typesafe
    end

    def resolve_endpoint(explicit_endpoint, provider)
      return explicit_endpoint.strip if explicit_endpoint && !explicit_endpoint.strip.empty?

      provider == :jina ? JINA_DEFAULT_ENDPOINT : DEFAULT_ENDPOINT
    end

    def resolve_model(explicit_model, provider)
      return explicit_model.strip if explicit_model && !explicit_model.strip.empty?

      provider == :jina ? JINA_DEFAULT_MODEL : DEFAULT_MODEL
    end

    def resolve_api_key
      key = if @api_key && !@api_key.to_s.strip.empty?
        @api_key
      elsif @provider == :jina
        ENV.fetch("JINA_API_KEY") { ENV.fetch("DECISION_API_KEY") }
      else
        ENV.fetch("DECISION_API_KEY") { ENV.fetch("TYPESAFE_API_KEY") }
      end

      normalized = key.to_s.strip.gsub(/\A["']|["']\z/, "").sub(/\ABearer\s+/i, "").strip
      if normalized.empty?
        raise ConfigurationError, "API anahtarı ortam değişkeni boş olamaz."
      end

      normalized
    rescue KeyError
      raise ConfigurationError,
            "API anahtarı tanımlı değil. TypeSafe Jev için DECISION_API_KEY (veya TYPESAFE_API_KEY), " \
            "ücretsiz Jina Classifier için JINA_API_KEY ortam değişkenini ayarlayın."
    end

    def perform_request(payload, api_key)
      body_json = JSON.generate(payload)
      start_ms = Process.clock_gettime(Process::CLOCK_MONOTONIC, :float_millisecond)

      response = if @http_requester
        @http_requester.call(endpoint: @endpoint, headers: build_headers(api_key), body: body_json)
      else
        execute_net_http(body_json, api_key)
      end

      elapsed_ms = (Process.clock_gettime(Process::CLOCK_MONOTONIC, :float_millisecond) - start_ms).round(2)
      code = response.code.to_i
      raw_body = response.body.to_s

      unless (200..299).cover?(code)
        raise ApiError.new(
          "Decision API HTTP #{code} hatası döndürdü: #{extract_error_detail(raw_body)}",
          status_code: code,
          response_body: raw_body
        )
      end

      HttpResponse.new(code: code, body: raw_body, latency_ms: elapsed_ms)
    rescue Net::OpenTimeout, Net::ReadTimeout => e
      raise TimeoutError, "Decision API zaman aşımına uğradı (#{e.class}: #{e.message})."
    rescue SocketError, IOError, SystemCallError, OpenSSL::SSL::SSLError => e
      raise NetworkError, "Decision API ağ bağlantı hatası (#{e.class}: #{e.message})."
    end

    def execute_net_http(body_json, api_key)
      uri = URI.parse(@endpoint)
      raise ConfigurationError, "Geçersiz Decision API URL: #{@endpoint}" unless uri.is_a?(URI::HTTP)

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")
      http.open_timeout = @open_timeout
      http.read_timeout = @read_timeout

      request = Net::HTTP::Post.new(uri.request_uri)
      build_headers(api_key).each { |header_name, header_value| request[header_name] = header_value }
      request.body = body_json

      http.request(request)
    end

    def build_headers(api_key)
      {
        "Authorization" => "Bearer #{api_key}",
        "Content-Type" => "application/json",
        "Accept" => "application/json"
      }
    end

    def parse_json_response(raw_body)
      raise ParseError, "Decision API boş yanıt döndürdü." if raw_body.strip.empty?

      parsed = JSON.parse(raw_body)
      unless parsed.is_a?(Hash)
        raise ParseError, "Decision API yanıtı JSON nesnesi (Hash) formatında değil."
      end

      parsed
    rescue JSON::ParserError => e
      raise ParseError, "Decision API JSON ayrıştırma hatası: #{e.message}"
    end

    def extract_error_detail(raw_body)
      return "boş hata gövdesi" if raw_body.strip.empty?

      parsed = JSON.parse(raw_body)
      if parsed.is_a?(Hash)
        detail = parsed["detail"] || parsed["error"]
        if detail.is_a?(Hash)
          (detail["message"] || detail["error_type"] || detail.to_s).to_s
        else
          (detail || parsed["message"] || raw_body[0, 200]).to_s
        end
      else
        raw_body[0, 200]
      end
    rescue JSON::ParserError
      raw_body[0, 200]
    end
  end
end
