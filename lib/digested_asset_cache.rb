# frozen_string_literal: true

class DigestedAssetCache
  DIGESTED_PATH = %r{\A/assets/(?:[\w-]+/)*[\w.-]+-[0-9a-f]{8}\.\w+\z}
  HEADERS = { 'cache-control' => 'public, max-age=31536000, immutable' }.freeze

  def initialize(app, root)
    @app = app
    @static = ActionDispatch::Static.new(app, root, headers: HEADERS)
  end

  def call(env)
    return @app.call(env) unless DIGESTED_PATH.match?(env['PATH_INFO'])

    @static.call(env)
  end
end
