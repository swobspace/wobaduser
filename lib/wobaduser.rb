require "wobaduser/version"
require 'net/ldap'
require 'active_support/core_ext/module'
require 'active_support/core_ext/hash'
require 'active_support/core_ext/date/conversions'
require 'string_addons'
require 'zeitwerk'

module Wobaduser
  class << self
    def loader
      @loader ||= Zeitwerk::Loader.for_gem
    end
  end

  def self.setup
    yield self
  end

  # timeout for ldap connections
  mattr_accessor :timeout
  @@timeout = 10

  # maximum bad password count
  mattr_accessor :maxbadpwdcount
  @@maxbadpwdcount = 7
end

Wobaduser.loader.ignore("#{__dir__}/string_addons.rb")
Wobaduser.loader.inflector.inflect('ldap' => 'LDAP')
Wobaduser.loader.setup
