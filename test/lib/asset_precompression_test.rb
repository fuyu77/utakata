# frozen_string_literal: true

require 'test_helper'
require_relative '../../lib/asset_precompression'

describe AssetPrecompression do
  describe '.call' do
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

  describe '.clean' do
    it '古い世代の圧縮ファイルを削除し、現行の世代と対象外のファイルは残す' do
      Dir.mktmpdir do |root|
        output = Pathname(root)
        config = Rails.application.config.assets.dup
        config.paths = []
        config.output_path = output
        assets = Propshaft::Assembly.new(config)
        unrelated = output.join('application-admin-12345678.css.gz')
        unrelated.write('other')

        %w[css js].each do |ext|
          3.times do |index|
            path = output.join("application-0000000#{index}.#{ext}")
            path.write('asset')
            FileUtils.touch(path, mtime: (index + 2).hours.ago.to_time)
            File.binwrite("#{path}.gz", Zlib.gzip('asset'))
          end
        end

        assets.processor.clean(2)
        AssetPrecompression.clean(output)

        %w[css js].each do |ext|
          assert_path_exists output.join("application-00000000.#{ext}.gz")
          assert_path_exists output.join("application-00000001.#{ext}.gz")
          refute_path_exists output.join("application-00000002.#{ext}.gz")
        end
        assert_path_exists unrelated
      end
    end

    it '元のCSSが残っていれば、期限切れで消えた圧縮ファイルを作り直す' do
      Dir.mktmpdir do |root|
        output = Pathname(root)
        config = Rails.application.config.assets.dup
        config.paths = []
        config.output_path = output
        assets = Propshaft::Assembly.new(config)
        source = output.join('application-00000000.css')
        source.write('body { color: black }')
        File.binwrite("#{source}.gz", Zlib.gzip('old'))
        FileUtils.touch("#{source}.gz", mtime: 2.hours.ago.to_time)
        assets.processor.clean(0)
        AssetPrecompression.clean(output)

        assert_equal source.binread, Zlib.gunzip(File.binread("#{source}.gz"))
      end
    end
  end
end
