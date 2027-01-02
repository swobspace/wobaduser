require 'timeout'
require 'spec_helper'
require 'yaml'

describe 'LDAP Authenticate' do
  let(:yaml_file) {ENV['AUTH_TEST_YAML']}
  let(:ldap_options) do
    YAML.load_file(yaml_file, aliases: true, symbolize_names: true)[:ldap_options].last
  end
  let(:ldap) { Wobaduser::LDAP.new(ldap_options: ldap_options, bind: false) }

  describe "with nonexistent login" do
    it "fails with errors" do
      result = ldap.authenticate(samaccountname: 'Quark', password: 'doesntmatter')
      expect(result.success?).to be_falsey
      expect(result.value).to be nil
      expect(result.messages.present?).to be_truthy
      puts result.messages.join("; ")
    end
  end

  describe "with existing login" do
    describe "and correct passwd" do
      it "returns user" do
        result = ldap.authenticate(samaccountname: ENV['AUTH_TEST_USER'], password: ENV['AUTH_TEST_PWD'])
        expect(result.success?).to be_truthy
        expect(result.value).to be_kind_of(Net::LDAP::Entry)
        puts result.messages
        puts result.value.inspect
      end
    end

    describe "and wrong passwd" do
      it "fails with errors" do
        result = ldap.authenticate(samaccountname: ENV['AUTH_TEST_USER'], password: 'wrong')
        expect(result.success?).to be_falsey
        errors = result.messages
        puts errors.join("; ")
        expect(errors.present?).to be_truthy
        expect(errors.any?{|x| x['Login failed']}).to be_truthy
        expect(errors.any?{|x| x['Invalid Credentials']}).to be_truthy
      end
    end
  end


end
