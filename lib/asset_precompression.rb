# frozen_string_literal: true

require 'zlib'

module AssetPrecompression
  def self.call(assets)
    %w[application.css application.js].each do |name|
      path = assets.config.output_path.join(assets.load_path.find(name).digested_path)
      File.binwrite("#{path}.gz", Zlib.gzip(path.binread, level: Zlib::BEST_COMPRESSION))
    end
  end
end
