# frozen_string_literal: true

require 'test_helper'
require_relative '../../lib/digested_asset_cache'

describe DigestedAssetCache do
  describe '#call' do
    it 'ダイジェスト付きの静的ファイルだけを1年間キャッシュする' do
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p("#{root}/assets")
        app = ActionDispatch::Static.new(->(_env) { [404, {}, []] }, root)
        request = Rack::MockRequest.new(DigestedAssetCache.new(app, root))

        %w[/assets/application-a81d511b.css /assets/application-c9ca8a32.js /assets/font-83c89cf6.woff2].each do |path|
          File.write(root + path, 'asset')

          assert_equal 'public, max-age=31536000, immutable', request.get(path)['cache-control']
          assert_equal 'public, max-age=31536000, immutable', request.head(path)['cache-control']
        end

        %w[/assets/application.css /logo-a81d511b.png].each do |path|
          File.write(root + path, 'asset')

          assert_equal 200, request.get(path).status
          assert_nil request.get(path)['cache-control']
        end
        assert_nil request.get('/assets/missing-a81d511b.js')['cache-control']
      end
    end

    it '同じ形式のパスでも動的なレスポンスにはキャッシュを設定しない' do
      app = DigestedAssetCache.new(->(_env) { [200, {}, ['response']] }, Rails.root.join('tmp').to_s)

      assert_nil Rack::MockRequest.new(app).get('/assets/application-a81d511b.css')['cache-control']
    end
  end
end
