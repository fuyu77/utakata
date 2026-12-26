# frozen_string_literal: true

require 'test_helper'
require_relative '../../lib/asset_precompression'

describe AssetPrecompression do
  it 'PropshaftによるURL変換後のCSSとJSをRailsからgzipで配信できる' do
    Dir.mktmpdir do |root|
      source = Pathname(root).join('src').tap(&:mkpath)
      source.join('application.css').write('body { background: url(icon.svg) }')
      source.join('application.js').write('console.log("短歌")')
      source.join('icon.svg').write('<svg/>')

      config = Rails.application.config.assets.dup
      config.paths = [source]
      config.output_path = Pathname(root).join('assets')
      config.manifest_path = config.output_path.join('.manifest.json')
      assets = Propshaft::Assembly.new(config)
      assets.processor.process
      AssetPrecompression.call(assets)

      static = ActionDispatch::Static.new(->(_env) { [404, {}, []] }, root)
      request = Rack::MockRequest.new(Rack::Deflater.new(static))
      %w[application.css application.js].each do |name|
        path = "/assets/#{assets.load_path.find(name).digested_path}"
        plain = request.get(path)
        gzip = request.get(path, 'HTTP_ACCEPT_ENCODING' => 'gzip')

        assert_equal 200, plain.status
        assert_nil plain['content-encoding']
        assert_equal 'gzip', gzip['content-encoding']
        assert_includes gzip['vary'].downcase, 'accept-encoding'
        assert_equal File.binread("#{root}#{path}.gz"), gzip.body.b
        assert_equal plain.body.b, Zlib.gunzip(gzip.body)
      end

      css = config.output_path.join(assets.load_path.find('application.css').digested_path)

      assert_includes css.read, assets.load_path.find('icon.svg').digested_path.to_s
      assert_equal 2, config.output_path.glob('*.gz').size
    end
  end
end
