# frozen_string_literal: true

require 'test_helper'

describe AboutsController do
  describe '#show' do
    it 'サイトのご案内を表示する' do
      get about_path

      assert_response :success
    end
  end
end
