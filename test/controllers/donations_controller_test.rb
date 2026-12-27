# frozen_string_literal: true

require 'test_helper'

describe DonationsController do
  describe '#index' do
    it '寄付のお願いを表示する' do
      get donations_path

      assert_response :success
    end
  end
end
