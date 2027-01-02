require 'timeout'

module Wobaduser
  class LDAP::Result
    attr_reader :code, :messages, :value

    # Wobaduser::LDAP::Status.new(...)
    #
    # [+:operation_result+] connection.get_operation_result
    # [+:code+]             result code
    # [+:message+]          error message
    # [+:value+]            object or value
    # 
    def initialize(options = {})
      @options  = options.symbolize_keys
      @code     = options.fetch(:code) { ops_code }
      @messages = (Array(options.fetch(:message, nil)) + Array(ops_message)).compact
      @value    = options.fetch(:value, nil)
    end

    def success?
      code == 0
    end

  private
    attr_reader :options

    def ops_code
      options.fetch(:operation_result).code
    end

    def ops_message
      options.fetch(:operation_result, nil)&.message
    end
  end
end
