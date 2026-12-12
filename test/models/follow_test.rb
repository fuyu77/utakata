# frozen_string_literal: true

require 'test_helper'

describe Follow do
  let(:user) { users(:hanako) }
  let(:author) { users(:taro) }
  let(:post) { posts(:taro_first) }

  it 'フォローは相手に、いいねは短歌の作者に通知する' do
    follow = user.follow(users(:jiro))
    like = user.follow(post)

    assert_equal users(:jiro).id, follow.user_id
    assert_equal author.id, like.user_id
    assert_equal 2, user.follows.where(read: false).count
  end

  it '自分はフォローできず、同じ対象への操作を繰り返しても重複しない' do
    assert_nil user.follow(user)
    assert_equal user.follow(author), user.follow(author)
    assert_equal user.follow(post), user.follow(post)
  end

  it '歌人のフォローと短歌のいいねを区別する' do
    user.follow(author)
    user.follow(post)

    assert_equal [author], user.following_by_type('User').to_a
    assert_equal 1, user.following_by_type_count('User')
    assert_equal 1, post.likes_count
  end

  it '歌人をフォロー解除してもその歌人の短歌へのいいねは残る' do
    user.follow(author)
    user.follow(post)
    user.stop_following(author)

    assert_not user.following?(author)
    assert user.following?(post)
    assert_nil user.stop_following(author)
  end

  it 'ブロック状態の行をフォロー中とみなさず、フォロー解除でも削除しない' do
    user.follow(author).update!(blocked: true)
    user.stop_following(author)

    assert_not user.following?(author)
    assert_equal 0, user.following_by_type_count('User')
    assert_equal 1, user.follows.count
  end

  it '短歌を削除するとその短歌のいいねだけが消える' do
    user.follow(author)
    user.follow(post)
    post.destroy!

    assert_equal [author], user.follows.map(&:followable)
  end

  it '退会すると自分と相手の両方向のフォローといいねが消える' do
    user.follow(author)
    author.follow(user)
    user.follow(post)
    author.follow(posts(:hanako_first))
    user.destroy!

    assert_empty Follow.all
  end
end
