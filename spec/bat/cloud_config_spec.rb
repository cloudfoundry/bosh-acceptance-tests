require 'spec_helper'
require 'tmpdir'
require 'bat/cloud_config'

describe Bat::CloudConfig do
  before { allow($stdout).to receive(:puts) }

  %w[alicloud aws azure openstack pve vsphere].each do |cpi|
    context "with the #{cpi} template" do
      let(:network) do
        {
          'name' => 'default',
          'type' => 'manual',
          'cidr' => '10.0.0.0/24',
          'static' => ['10.0.0.10 - 10.0.0.20'],
          'gateway' => '10.0.0.1',
          'cloud_properties' => {},
        }
      end
      let(:cloud_config) { described_class.new('cpi' => cpi, 'properties' => { 'networks' => [network] }) }
      let(:subnet) { YAML.load_file(cloud_config.to_path)['networks'].last['subnets'].first }

      after { cloud_config.delete }

      it 'renders the reserved ranges' do
        network['reserved'] = ['10.0.0.2 - 10.0.0.9']

        expect(subnet['reserved']).to eq(['10.0.0.2 - 10.0.0.9'])
      end

      it 'renders no reserved ranges when the network omits them' do
        expect(subnet['reserved']).to be_nil
        expect(subnet['static']).to eq(['10.0.0.10 - 10.0.0.20'])
      end
    end
  end
end
