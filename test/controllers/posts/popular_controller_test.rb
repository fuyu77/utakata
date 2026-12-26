# frozen_string_literal: true

require 'test_helper'

describe Posts::PopularController do
  describe '#index' do
    it 'トップページと寄付ページのOGPに共通ロゴの絶対URLを使う' do
      [root_path, donations_path].each do |path|
        get path

        assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}/icons/utakata.png"
      end
    end

    it '人気順に投稿を表示する' do
      PopularPost.create!(post: posts(:taro_first), position: 1)
      PopularPost.create!(post: posts(:hanako_first), position: 2)

      get posts_popular_index_path

      assert_response :success
      assert_select '.vertical.tanka-index .bi-suit-heart-fill'
      assert_operator response.body.index(posts(:taro_first).tanka), :<,
                      response.body.index(posts(:hanako_first).tanka)
    end

    it '一覧の前後に「新しい歌」へのリンクを表示する' do
      get posts_popular_index_path

      assert_select '.toggle-button-group a[href=?]', posts_path, count: 2
    end
  end
end
