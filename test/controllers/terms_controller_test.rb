# frozen_string_literal: true

require 'test_helper'

describe TermsController do
  describe '#index' do
    it '利用規約を表示する' do
      get terms_path

      assert_response :success
      assert_select 'title', text: /利用規約/
    end
  end
end
