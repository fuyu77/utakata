# frozen_string_literal: true

require_relative '../asset_precompression'

# PropshaftがCSS内のURLを書き換えた後のファイルを圧縮する。
Rake::Task['assets:precompile'].enhance do
  AssetPrecompression.call(Rails.application.assets)
end
