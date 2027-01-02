require 'timeout'
require 'spec_helper'
Ops = Struct.new(:code, :message)

describe 'Wobaduser::LDAP::Result' do
  describe "with operation_result" do
    let(:operation_result) do
      Ops.new(42, "Stuff")
    end

    it "explicit code takes precedence" do
      result = Wobaduser::LDAP::Result.new(operation_result: operation_result, code: 41,
                                           message: "Explicit message", value: 99)
      expect(result.code).to eq(41)
      expect(result.messages[0]).to match(/Explicit message/)
      expect(result.messages[1]).to match(/Stuff/)
      expect(result.value).to eq(99)
      expect(result.success?).to be_falsey
    end  

    it "implicit code/message from operation_result" do
      result = Wobaduser::LDAP::Result.new(operation_result: operation_result,
                                           value: 99)
      expect(result.code).to eq(42)
      expect(result.messages[0]).to match(/Stuff/)
      expect(result.messages[1]).to be_nil
      expect(result.value).to eq(99)
      expect(result.success?).to be_falsey
    end
  end

  describe "without operation_result" do
    it "no code -> error" do
      expect {
        Wobaduser::LDAP::Result.new()
      }.to raise_error(KeyError)
    end
    
    it "code is mandantory, message optional" do
      result = Wobaduser::LDAP::Result.new(code: 11)
      expect(result.code).to eq(11)
      expect(result.messages).to be_empty
      expect(result.value).to be_nil
      expect(result.success?).to be_falsey
    end
  end
end
