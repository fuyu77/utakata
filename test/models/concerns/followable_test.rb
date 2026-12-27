# frozen_string_literal: true

require 'test_helper'

describe Followable do
  describe '#followers_count' do
    it '対象の歌人をフォローした人数を返し、短歌へのいいねは数えない' do
      author = users(:hanako)
      users(:taro).follow(author)
      users(:jiro).follow(posts(:hanako_first))

      assert_equal 1, author.followers_count
    end

    it '指定した歌人をフォロワー数から除く' do
      author = users(:hanako)
      users(:taro).follow(author)
      users(:jiro).follow(author)

      assert_equal 1, author.followers_count(excluding: [users(:taro).id])
    end
  end
end
