# encoding: utf-8
require_relative "../spec_helper"
require "gelf_redux"

describe LogStash::Outputs::Gelf do

  let(:host) { "localhost" }
  let(:port) { rand(1024..65535) }

  it "should register without errors" do
    plugin = LogStash::Plugin.lookup("output", "gelf").new("host" => host, "port" => port)
    expect { plugin.register }.to_not raise_error
  end

  describe "transport selection" do
    it "uses UDP by default" do
      plugin = LogStash::Outputs::Gelf.new("host" => host, "port" => port)
      plugin.register
      expect(plugin.gelf.instance_variable_get(:@sender)).to be_a(GELF::Transport::UDP)
    end

    context "with a TCP listener" do
      let(:server) { TCPServer.new("127.0.0.1", 0) }
      after(:each) { server.close }

      it "uses TCP when the protocol is TCP" do
        plugin = LogStash::Outputs::Gelf.new("host" => "127.0.0.1", "port" => server.addr[1], "protocol" => "TCP")
        plugin.register
        expect(plugin.gelf.instance_variable_get(:@sender)).to be_a(GELF::Transport::TCP)
      end
    end
  end

  describe "#send" do

    subject { LogStash::Outputs::Gelf.new("host" => host, "port" => port ) }

    let(:properties) { { "message" => "This is a message!"} }
    let(:event)      { LogStash::Event.new(properties) }
    let(:gelf)       { GELF::Notifier.new(host, port, subject.chunksize) }

    before(:each) do
      subject.inject_client(gelf)
      subject.register
    end

    it "sends the generated event to gelf" do
      expect(subject.gelf).to receive(:notify!).with(hash_including("short_message"=>"This is a message!",
                                                                    "full_message"=>"This is a message!"),
                                                     hash_including(:timestamp))
      subject.receive(event)
    end
  end
end
