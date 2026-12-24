require 'system/spec_helper'

describe 'with release, stemcell and failed deployment', core: true do
  before(:all) do
    @requirements.requirement(@requirements.stemcell)
    @requirements.requirement(@requirements.release)
    load_deployment_spec
    @requirements.update_cloud_config(@spec)
  end

  before do
    reload_deployment_spec
    use_canaries(1)
    use_pool_size(2)
    use_instance_count(2)
    # use_failing_job changes @spec, so render the good manifest first.
    @deployment_manifest_good = with_deployment
    use_failing_job
    @deployment_manifest_bad = with_deployment
  end

  after do
    bosh("-d #{@deployment_manifest_good.name} delete-deployment --force")

    @deployment_manifest_good.delete
    @deployment_manifest_bad.delete
  end

  context 'A brand new deployment' do
    it 'should stop the deployment if the canary fails' do
      failed_deployment_result = bosh_safe("-d #{@deployment_manifest_bad.name} deploy #{@deployment_manifest_bad.to_path}")

      # possibly check for:
      # Error 400007: 'batlight/0' is not running after update
      expect(failed_deployment_result).to_not succeed

      events(get_most_recent_task_id, 'error').each do |event|
        expect(event['task']).to_not match(/^batlight\/.* (1)/) if event['stage'] == 'Updating instance'
      end
    end
  end

  context 'A deployment already exists' do
    it 'should stop the deployment if the canary fails' do
      expect(bosh_safe("-d #{@deployment_manifest_good.name} deploy #{@deployment_manifest_good.to_path}")).to succeed

      # possibly check for:
      # Error 400007: 'batlight/0' is not running after update
      expect(bosh_safe("-d #{@deployment_manifest_bad.name} deploy #{@deployment_manifest_bad.to_path}")).to_not succeed

      events(get_most_recent_task_id, 'error').each do |event|
        expect(event['task']).to_not match(/^batlight\/.* (1)/) if event['stage'] == 'Updating instance'
      end
    end
  end
end
