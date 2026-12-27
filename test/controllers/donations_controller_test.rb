# frozen_string_literal: true

require 'test_helper'

describe DonationsController do
  describe '#index' do
    it '寄付のお願いを表示する' do
      get donations_path

      assert_response :success
      assert_select 'title', text: /寄付のお願い/
    end

    it '寄付ページのOGPに共通ロゴの絶対URLを使う' do
      get donations_path

      assert_select 'meta[property="og:image"][content=?]', "#{request.base_url}/icons/utakata.png"
    end
  end
end
