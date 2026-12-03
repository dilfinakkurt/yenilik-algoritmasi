# frozen_string_literal: true

$stdout.sync = true
$stderr.sync = true

[
  File.expand_path("lib", __dir__.to_s),
  File.expand_path("lib", Dir.pwd)
].uniq.each do |path|
  $LOAD_PATH.unshift(path) if Dir.exist?(path) && !$LOAD_PATH.include?(path)
end

require "cli"

if $PROGRAM_NAME == __FILE__
  exit(Yenilik::CLI.new.run(ARGV))
end
