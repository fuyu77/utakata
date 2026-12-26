const path = require('node:path');
const { globSync } = require('node:fs');
const webpack = require('webpack');
const CompressionPlugin = require('compression-webpack-plugin');
const { PurgeCSSPlugin } = require('purgecss-webpack-plugin');

const PATHS = {
  src: path.join(__dirname, '../../app/views'),
};

module.exports = {
  mode: 'production',
  entry: {
    application: './app/assets/javascripts/application.js',
  },
  module: {
    rules: [
      {
        test: /\.svg$/i,
        include: path.dirname(require.resolve('bootstrap-icons/package.json')),
        type: 'asset/inline',
      },
      {
        test: /\.js$/,
        exclude: /node_modules/,
        use: 'babel-loader',
      },
    ],
  },
  output: {
    path: path.resolve(__dirname, '..', '..', 'app/assets/builds'),
  },
  performance: {
    maxEntrypointSize: 300000,
  },
  plugins: [
    new webpack.optimize.LimitChunkCountPlugin({ maxChunks: 1 }),
    new PurgeCSSPlugin({
      paths: globSync('**/*', { cwd: PATHS.src, withFileTypes: true })
        .filter((entry) => entry.isFile())
        .map((entry) => path.join(entry.parentPath, entry.name)),
      safelist: ['tate', 'user_avatar', 'modal-backdrop'],
    }),
    new CompressionPlugin({
      test: /\.(js|css)$/i,
    }),
  ],
};
