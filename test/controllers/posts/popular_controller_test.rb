# frozen_string_literal: true

require 'test_helper'

describe Posts::PopularController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '「注目の歌」では集計した順位どおりに短歌を表示する' do
      PopularPost.create!(post: posts(:taro_first), position: 1)
      PopularPost.create!(post: posts(:hanako_first), position: 2)

      get posts_popular_index_path

      assert_response :success
      assert_operator response.body.index(posts(:taro_first).tanka), :<,
                      response.body.index(posts(:hanako_first).tanka)
    end

    it '「注目の歌」からブロックした歌人の短歌を除く' do
      PopularPost.create!(post: posts(:taro_first), position: 1)
      PopularPost.create!(post: posts(:jiro_first), position: 2)
      users(:hanako).block_user!(users(:taro))
      sign_in users(:hanako)

      get root_path

      assert_includes response.body, posts(:jiro_first).tanka
      assert_not_includes response.body, posts(:taro_first).tanka
    end
  end
end
