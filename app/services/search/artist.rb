module Search
    class Artist < Search::Base
  
      class << self
        def search_fields
          [
            [
              get_translate_key('model_fields'),
              [
                {
                  name: 'ids', type: 'remote_select_field',
                  ransack_field_name: 'id_in',
                  label: get_translate_key('ids'),
                  props: lambda do |helper|
                    {
                      placeholder: get_translate_key('select_artists'),
                      filter_url: helper.get_index_url_for_model(:artist, format: :json),
                    }
                  end
                },
                {
                  name: 'name', type: 'text_field',
                  ransack_field_name: 'name_cont',
                  label: get_translate_key('name')
                },
                {
                  name: 'number_of_albums_between', type: 'range_number_field',
                  scope_name: 'with_albums_count_in_range',
                  filter_label: get_translate_key('number_of_albums'),
                  label: get_translate_key('number_of_albums_between')
                },
                {
                  name: 'has_albums', type: 'boolean_field',
                  scope_name: 'has_albums',
                  label: get_translate_key('has_albums')
                }
              ]
            ],

            base_timestamp_fields
          ]
        end
  
        def filter_templates
          [
            # test filter templates
            {
              name: 'by_artist_pearl_jam',
              label: get_translate_key('template.by_artist_id_118_test'), # by artist id 118 is Pearl Jam
              filters: lambda do |helper|
                [from_search_field('ids', get_collection_by_model_ids(:artist, [118]), helper)]
              end
            },
            # test filter templates
  
            {
              name: 'artists_have_more_than_or_equal_to_10_albums',
              label: get_translate_key('template.artists_have_more_than_or_equal_to_10_albums'),
              filters: lambda do |helper|
                [from_search_field('ids', load_artists_by_number_albums(10, true), helper)]
              end
            },
            {
              name: 'artists_have_fewer_than_or_equal_to_1_albums',
              label: get_translate_key('template.artists_have_fewer_than_or_equal_to_1_albums'),
              filters: lambda do |helper|
                [from_search_field('ids', load_artists_by_number_albums(1, false), helper)]
              end
            },
            {
              name: 'artists_with_no_albums',
              label: get_translate_key('template.artists_with_no_albums'),
              filters: lambda do |helper|
                [from_search_field('has_albums', false, helper)]
              end
            }
          ] + base_template_fields
        end
  
        def model
          'Artist'
        end
  
        def load_artists_by_number_albums(album_count_threshold = 10, at_least_threshold = true)
          if at_least_threshold
            album_counts_by_artist_id = ::Artist.artist_ids_with_most_albums(album_count_threshold)
          else
            album_counts_by_artist_id = ::Artist.artist_ids_with_fewest_albums(album_count_threshold)
          end
  
          artist_options = get_collection_by_model_ids(:artist, album_counts_by_artist_id.keys)
          artist_options.each do |artist_option|
            album_count = album_counts_by_artist_id.find { |artist_id, _| artist_id == artist_option.last }&.last
            artist_option[0] = "#{artist_option[0]} - #{pluralize(album_count, 'album')}"
          end
  
          artist_options
        end
      end
    end
  end
  