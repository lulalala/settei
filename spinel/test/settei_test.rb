# Run under Spinel with ActiveSupport on the include path, since Settei
# gets indifferent key access from ActiveSupport on every engine:
#
#   cd spinel && spin test -- -I "$(bundle exec ruby -e 'puts Gem.loaded_specs["activesupport"].full_gem_path')/lib"
#
# Without it keys are left as they are, and the symbol lookups below miss.
require "settei"
require "yaml"

dir = "/tmp/settei_spin_test"
Dir.mkdir(dir) unless Dir.exist?(dir)
File.write("#{dir}/default.yml", "answer: 42\nhosts:\n  default:\n    protocol: https\n    domain: example.com\n    port: 8080\ngoogle:\n  api: foo\n")

loader = Settei::Loaders::SimpleLoader.new(dir: dir)
hash = loader.load.as_hash
puts hash.class

s = Settei::Base.new(hash)
puts s.dig(:answer)
puts s.dig(:google, :api)
puts s.dig("google", "api")
puts s.fetch(:answer)
puts s.key?(:answer)
puts s.dig_and_wrap(:google).class
puts s.dig_and_wrap(:google).dig(:api)
puts s.merge("x" => 1).key?("x")
puts s.merge({"y" => 1}, {"z" => 2}).key?("z")
m = Settei::Base.new({"a" => 1})
m.merge!(foo: 2, bar: 3)
puts m.fetch(:foo)
puts m.fetch(:bar)

env = loader.as_env_value
puts env.length > 0
puts Settei::Loaders::SimpleLoader.new(dir: dir).as_hash rescue puts "not loaded"

require_relative "../../lib/settei/extensions/host_url"
class AppSetting < Settei::Base
  include Settei::Extensions::HostUrl
end
a = AppSetting.new(hash)
puts a.host
puts a.host(:default, subdomain: "www")
puts a.host(:default, port: false, protocol: "http")
