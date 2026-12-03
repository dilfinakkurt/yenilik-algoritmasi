# frozen_string_literal: true

[
  __dir__.to_s,
  File.expand_path("test", Dir.pwd)
].uniq.each do |path|
  $LOAD_PATH.unshift(path) if Dir.exist?(path) && !$LOAD_PATH.include?(path)
end

require "test_helper"
require "scoring_test"
require "triz_matrix_test"
require "decision_engine_test"
require "scenario_manager_test"
