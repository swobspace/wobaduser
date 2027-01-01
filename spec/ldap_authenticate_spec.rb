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
      user = ldap.authenticate(samaccountname: 'Quark', password: 'doesntmatter')
      expect(user).to be nil
      expect(ldap.errors.present?).to be_truthy
      puts ldap.errors.join("; ")
    end
  end

  describe "with existing login" do
    describe "and correct passwd" do
      it "returns user" do
        user = ldap.authenticate(samaccountname: ENV['AUTH_TEST_USER'], password: ENV['AUTH_TEST_PWD'])
        expect(user).to be_kind_of(Net::LDAP::Entry)
        puts ldap.errors.inspect
        expect(ldap.errors.present?).to be_falsey
        puts user.inspect
      end
    end

    describe "and wrong passwd" do
      it "fails with errors" do
        user = ldap.authenticate(samaccountname: ENV['AUTH_TEST_USER'], password: 'wrong')
        expect(user).to be nil
        errors = ldap.errors
        puts errors.join("; ")
        expect(errors.present?).to be_truthy
        expect(errors.any?{|x| x['Login failed']}).to be_truthy
        expect(errors.any?{|x| x['Invalid Credentials']}).to be_truthy
      end
    end
  end


end
