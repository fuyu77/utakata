# frozen_string_literal: true

require 'test_helper'

describe AboutController do
  describe '#index' do
    it 'サイトのご案内を表示する' do
      get about_index_path

      assert_response :success
      assert_select 'title', text: /サイトのご案内/
    end
  end
end
