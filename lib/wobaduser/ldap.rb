require 'timeout'
require 'net/ldap'

module Wobaduser
  class LDAP
    attr_reader :ldap_options, :errors

    ResultCodeSuccess = 0
    ResultCodeCredentialsInvalid = 49
    ResultCodeUserNotFound = 404
    ResultCodeMultipleUsersFound = 406
    ResultCodeUserLocked = 423

    # Wobaduser::LDAP.new({ldap_options: {}, bind: true})
    #
    # [+:ldap_options+]   for possible ldap options see Net::LDAP::new
    # [+:bind+]           true: bind on initialize, false: bind on later operations
    #
    def initialize(options = {})
      options.symbolize_keys!
      reset_errors
      @ldap_options = options.fetch(:ldap_options).symbolize_keys!
      do_bind = options.fetch(:bind, true)
      connection(ldap_options: @ldap_options, bind: do_bind)
    end

    # execute ldap search operation
    #
    # for possible ldap options see Net::LDAP#search
    #
    def search(options = {})
      reset_errors
      options.symbolize_keys!
      begin
	result = connection.search(options)
	add_error(operation_error(connection))
      rescue => e
	result = []
	add_error(e.message)
      end
      result
    end

    # returns last ldap operation error, if any
    #
    def operation_error(connection)
      if connection.get_operation_result.code != ResultCodeSuccess
        "#{connection.get_operation_result.code}: #{connection.get_operation_result.message}"
      end
    end

    # Wobaduser::LDAP::Result.new() = authenticate(credentials)
    # mandantory options:
    # * one of: :userprincipalname, :mail or :samaccountname
    # * :password
    #
    def authenticate(credentials = {})
      reset_errors
      credentials = credentials.symbolize_keys
      if ([:userprincipalname, :mail, :samaccountname] & credentials.keys).empty?
        raise ArgumentError, 
              "missing identifier like :userprincipalname, :mail or :samaccountname"
      end
      password = credentials.fetch(:password)

      filter = build_auth_filter(credentials)
      result = search_login(filter)
      unless result.success?
        return result
      end
      user = result.value

      # -- authenticate via new ldap connection
      ldap_options_without_auth = ldap_options.except(:auth)
      Net::LDAP.open(ldap_options_without_auth) do |myconn|
        if myconn.bind(:method => :simple,
                     :username => user[:userprincipalname][0],
                     :password => password)
          return Result.new(code: ResultCodeSuccess, value: user)
        else
          add_error("Login failed")
	  add_error(operation_error(myconn))
          return Result.new(operation_result: myconn.get_operation_result,
                            message: "Login failed")
        end
      end
    end
 
  private
    attr_reader :connection

    def add_error(message)
      return if message.nil?
      @errors << message
    end

    def reset_errors
      @errors = []
    end

    def connected?
      !!@connected
    end

    def connection(options ={})
      return @connection if @connected
      @connected = false
      reset_errors
      options.symbolize_keys!
      @connection ||= Net::LDAP.new(options.fetch(:ldap_options))
      if options.fetch(:bind, true)
	begin
	  Timeout::timeout(Wobaduser.timeout) { 
	    if @connection.bind
	      @connected = true
	    else
              add_error(operation_error(connection))
	    end
	  }
        rescue Timeout::Error => e
          add_error("Timeout: could not bind to server within #{Wobaduser.timeout} seconds")
        rescue Net::LDAP::Error => e
          add_error(e.message)
        rescue => e
          add_error(e.message)
        end
      end
      @connection
    end

    def build_auth_filter(credentials)
      credentials = credentials.except(:password)
      filter = Net::LDAP::Filter.eq('objectClass', 'user') & 
               ~(Net::LDAP::Filter.ex('UserAccountControl:1.2.840.113556.1.4.803', 2))
      credentials.each_pair do |key, value|
        filter = filter & Net::LDAP::Filter.eq(key, value)
      end
      filter
    end

    def search_login(filter)
      begin
	result = connection.search(filter: filter)
	add_error(operation_error(connection))
      rescue => e
	add_error(e.message)
        return Result.new(operation_result: connection.get_operation_result)
      end

      if result.size < 1
        msg = "No valid user found"
        add_error(msg)
        return Result.new(code: ResultCodeUserNotFound, message: msg)
      elsif result.size > 1
        msg = "Multiple entries found, need exactly one entry for authentication"
        add_error(msg)
        return Result.new(code: ResultCodeMultipleUsersFound, message: msg)
      end

      user = result.first
      if (user[:badpwdcount].first).to_i >= Wobaduser.maxbadpwdcount
        msg = "Max bad password count reached (#{Wobaduser.maxbadpwdcount}), " +
              "abort authentication"
        add_error(msg)
        return Result.new(code: ResultCodeUserLocked, message: msg)
      end
      return Result.new(code: ResultCodeSuccess, value: user)
    end
  end
end
