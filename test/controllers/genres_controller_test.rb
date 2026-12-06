require "test_helper"

class GenresControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:admin_user)
    @genre = genres(:rock)
  end

  test "should get index" do
    get genres_url
    assert_response :success
  end

  test "should get new" do
    get new_genre_url
    assert_response :success
  end

  test "should create genre" do
    assert_difference("Genre.count") do
      post genres_url, params: { genre: { name: @genre.name } }
    end

    assert_redirected_to genre_url(Genre.last)
  end

  test "should show genre" do
    get genre_url(@genre)
    assert_response :success
  end

  test "should get edit" do
    get edit_genre_url(@genre)
    assert_response :success
  end

  test "should update genre" do
    patch genre_url(@genre), params: { genre: { name: @genre.name } }
    assert_redirected_to genre_url(@genre)
  end

  test "should destroy genre" do
    @genre = @genre.dup
    @genre.save!

    assert_difference("Genre.count", -1) do
      delete genre_url(@genre)
    end

    assert_redirected_to genres_url
  end
end
