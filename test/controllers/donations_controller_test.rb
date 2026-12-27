# frozen_string_literal: true

require 'test_helper'

describe DonationsController do
  describe '#show' do
    it '寄付のお願いを表示する' do
      get donation_path

      assert_response :success
    end
  end
end
