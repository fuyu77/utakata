# frozen_string_literal: true

require 'test_helper'

describe NotificationsController do
  include Devise::Test::IntegrationHelpers

  describe '#index' do
    it '未読のいいねとフォローの合計を表示し、通知を開くと既読になって件数が消える' do
      user = users(:hanako)
      users(:saburo).follow(user).update!(read: true)
      like = users(:taro).follow(posts(:hanako_first))
      follow = users(:jiro).follow(user)
      sign_in user

      get root_path

      assert_select '#notifications-count', text: '2'

      get notifications_path

      assert_response :success
      assert_select '#notifications-count', text: ''
      assert_predicate like.reload, :read?
      assert_predicate follow.reload, :read?
    end
  end
end
