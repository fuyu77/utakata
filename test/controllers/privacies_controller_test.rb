# frozen_string_literal: true

require 'test_helper'

describe PrivaciesController do
  describe '#show' do
    it 'プライバシーポリシーを表示する' do
      get privacy_path

      assert_response :success
    end
  end
end
