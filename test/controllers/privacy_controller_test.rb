# frozen_string_literal: true

require 'test_helper'

describe PrivacyController do
  describe '#index' do
    it 'プライバシーポリシーを表示する' do
      get privacy_index_path

      assert_response :success
    end
  end
end
