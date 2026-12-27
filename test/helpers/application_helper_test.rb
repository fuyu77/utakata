# frozen_string_literal: true

require 'test_helper'

class ApplicationHelperTest < ActionView::TestCase
  { small: 20, medium: 35, original: 75 }.each do |size, pixels|
    test "avatar_image_tag は#{size}の画像を#{pixels}px四方で表示する" do
      user = users(:hanako)
      user.update!(avatar_file_name: 'avatar.png', avatar_content_type: 'image/png')

      render html: avatar_image_tag(user, size)

      assert_select "img[width='#{pixels}'][height='#{pixels}'][src=?]", user.avatar.url(size)
    end
  end

  test 'og_image_url はプロトコル省略形式の画像URLにhttpsを補う' do
    assert_equal 'https://cdn.example.com/avatar.png', og_image_url('//cdn.example.com/avatar.png')
  end
end
