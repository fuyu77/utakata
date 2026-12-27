# frozen_string_literal: true

require 'zlib'

module AssetPrecompression
  TARGETS = %w[application.css application.js].freeze

  def self.call(assets)
    TARGETS.each do |name|
      compress(assets.config.output_path.join(assets.load_path.find(name).digested_path))
    end
  end

  # Propshaftは二重拡張子の.gzを元ファイルとは別に世代管理する。
  def self.clean(output_path)
    output_path.glob('application-*.{css,js}{,.gz}').each do |path|
      name = path.basename.to_s.delete_suffix('.gz')
      logical_path, digest = Propshaft::Asset.extract_path_and_digest(name)
      next unless digest && TARGETS.include?(logical_path)

      source = output_path.join(name)
      if path.extname == '.gz'
        path.delete unless source.file?
      else
        # assets:clean[0] では現行の.gzも削除されることがある。
        compress(source) unless File.exist?("#{source}.gz")
      end
    end
  end

  def self.compress(path)
    File.binwrite("#{path}.gz", Zlib.gzip(path.binread, level: Zlib::BEST_COMPRESSION))
  end
  private_class_method :compress
end
