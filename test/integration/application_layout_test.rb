# frozen_string_literal: true

require 'test_helper'

class ApplicationLayoutTest < ActionDispatch::IntegrationTest
  test 'トップページではサイト名とサイトの説明を共有プレビューにも使う' do
    get root_path

    assert_site_metadata 'Utakata - 短歌投稿サイト', '短歌を投稿・共有できるサイトです。あなたの作品を縦書きで美しく表現します。'
  end

  test '寄付ページではページ固有のタイトルと説明を共有プレビューにも使う' do
    get donations_path

    assert_site_metadata '寄付のお願い - 短歌投稿サイトUtakata', 'Utakataへの寄付をお願いします。'
  end

  private

  def assert_site_metadata(title, description)
    assert_select 'title', text: title
    assert_select 'meta[name="description"][content=?]', description
    assert_select 'meta[property="og:title"][content=?]', title
    assert_select 'meta[property="og:description"][content=?]', description
    assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}/icons/utakata.png"
  end
end
