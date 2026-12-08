module Search
  class Track < Search::Base
    class << self
      def narrow_by_name(relation, keyword, associations: false)
        return relation unless keyword.is_a?(String) && !keyword.include?("\0")

        token = keyword.scan(/[[:alnum:]]{3,}/).max_by(&:length)
        return relation unless token

        # Ransack still applies the original condition to the indexed candidates.
        names = ::Track.where("tracks.id IN (SELECT rowid FROM track_names_fts WHERE track_names_fts MATCH ?)", %("#{token}"))
        return relation.merge(names) unless associations

        candidates = names
          .or(::Track.where(album_id: ::Album.ransack(title_cont: keyword).result.select(:id)))
          .or(::Track.where(genre_id: ::Genre.ransack(name_cont: keyword).result.select(:id)))
          .or(::Track.where(media_type_id: ::MediaType.ransack(name_cont: keyword).result.select(:id)))

        relation.where(id: candidates.select(:id))
      end

      def search_fields
        [
          [
            get_translate_key('model_fields'),
            [
              {
                name: 'ids', type: 'remote_select_field',
                ransack_field_name: 'id_in',
                label: get_translate_key('ids'),
                props: lambda do |_helper|
                  field_properties_builder = lambda do |helper|
                    {
                      placeholder: get_translate_key('select_tracks'),
                      filter_url: helper.get_index_url_for_model(:track, format: :json),
                    }
                  end

                  field_properties_builder
                end
              },
              {
                name: 'name', type: 'text_field',
                ransack_field_name: 'name_cont',
                label: get_translate_key('name')
              },
              {
                name: 'composer', type: 'text_field',
                ransack_field_name: 'composer_cont',
                label: get_translate_key('composer')
              },
              {
                name: 'milliseconds_between', type: 'range_number_field',
                ransack_field_name: 'milliseconds_between',
                label: get_translate_key('milliseconds_between'),
                filter_label: get_translate_key('milliseconds')
              },
              {
                name: 'bytes_between', type: 'range_number_field',
                ransack_field_name: 'bytes_between',
                label: get_translate_key('bytes_between'),
                filter_label: get_translate_key('bytes')
              },
              {
                name: 'unit_price_between', type: 'range_number_field',
                ransack_field_name: 'unit_price_between',
                label: get_translate_key('unit_price_between'),
                filter_label: get_translate_key('unit_price')
              },
              {
                name: 'name_or_composer_contains', type: 'text_field',
                ransack_field_name: 'name_or_composer_cont',
                label: get_translate_key('name_or_composer_contains')
              },
              {
                name: 'album_or_genre_or_media_type_contains', type: 'text_field',
                ransack_field_name: 'album_title_or_genre_name_or_media_type_name_cont',
                label: get_translate_key('album_or_genre_or_media_type_contains')
              },
              {
                name: 'album_ids', type: 'remote_select_field',
                ransack_field_name: 'album_id_in',
                label: get_translate_key('by_albums'),
                props: lambda do |_helper|
                  field_properties_builder = lambda do |helper|
                    {
                      placeholder: get_translate_key('select_albums'),
                      filter_url: helper.get_index_url_for_model(:album, format: :json),
                    }
                  end

                  field_properties_builder
                end
              },
              {
                name: 'genre_ids', type: 'remote_select_field',
                ransack_field_name: 'genre_id_in',
                label: get_translate_key('by_genres'),
                props: lambda do |_helper|
                  field_properties_builder = lambda do |helper|
                    {
                      placeholder: get_translate_key('select_genres'),
                      filter_url: helper.get_index_url_for_model(:genre, format: :json),
                    }
                  end

                  field_properties_builder
                end
              },
              {
                name: 'media_type_ids', type: 'remote_select_field',
                ransack_field_name: 'media_type_id_in',
                label: get_translate_key('by_media_types'),
                props: lambda do |_helper|
                  field_properties_builder = lambda do |helper|
                    {
                      placeholder: get_translate_key('select_media_types'),
                      filter_url: helper.get_index_url_for_model(:media_type, format: :json),
                    }
                  end

                  field_properties_builder
                end
              },
              {
                name: 'has_invoices', type: 'boolean_field',
                scope_name: 'has_invoices',
                label: get_translate_key('has_invoices')
              },
              {
                name: 'has_composers', type: 'boolean_field',
                scope_name: 'has_composers',
                label: get_translate_key('has_composers')
              }
            ]
          ],
          [
            get_translate_key('album_fields'),
            [
              {
                name: 'album_title', type: 'text_field',
                ransack_field_name: 'album_title_cont',
                label: get_translate_key('album_title')
              },
            ]
          ],
          [
            get_translate_key('media_type_fields'),
            [
              {
                name: 'media_type_name', type: 'text_field',
                ransack_field_name: 'media_type_name_cont',
                label: get_translate_key('media_type_name')
              },
            ]
          ],
          [
            get_translate_key('genre_fields'),
            [
              {
                name: 'genre_name', type: 'text_field',
                ransack_field_name: 'genre_name_cont',
                label: get_translate_key('genre_name')
              },
            ]
          ],

          base_timestamp_fields
        ]
      end

      def filter_templates
        [
          # test filter templates
          {
            name: 'album_title_contains_rock',
            label: get_translate_key('template.album_title_contains_rock_test'),
            filters: [
              from_search_field('album_title', 'Rock'),
            ]
          },
          {
            name: 'album_ids_141_2_and_genre_ids_2', # Greatest Hits and Balls to the Wall, genre Jazz
            label: get_translate_key('template.album_ids_141_2_and_genre_ids_2_test'),
            filters: lambda do |helper|
              [
                from_search_field('album_ids', ['141', '2'], helper),
                from_search_field('genre_ids', ['2'], helper),
              ]
            end
          },
          # test filter templates

          {
            name: 'top_10_tracks_with_most_orders',
            label: get_translate_key('template.top_10_tracks_with_most_orders'),
            filters: lambda do |helper|
              [from_search_field('ids', load_tracks_by_number_invoices(10, true), helper)]
            end
          },
          {
            name: 'top_10_tracks_with_fewest_orders',
            label: get_translate_key('template.top_10_tracks_with_fewest_orders'),
            filters: lambda do |helper|
              [from_search_field('ids', load_tracks_by_number_invoices(10, false), helper)]
            end
          },
          {
            name: 'albums_that_have_25_or_more_tracks',
            label: get_translate_key('template.albums_that_have_25_or_more_tracks'),
            filters: lambda do |helper|
              [from_search_field('album_ids', load_album_by_number_tracks(25, true), helper)]
            end
          },
          {
            name: 'albums_that_have_2_or_fewer_tracks',
            label: get_translate_key('template.albums_that_have_2_or_fewer_tracks'),
            filters: lambda do |helper|
              [from_search_field('album_ids', load_album_by_number_tracks(2, false), helper)]
            end
          },
          {
            name: 'genres_that_have_25_or_more_tracks',
            label: get_translate_key('template.genres_that_have_25_or_more_tracks'),
            filters: lambda do |helper|
              [from_search_field('genre_ids', load_genre_by_number_tracks(20, true), helper)]
            end
          },
          {
            name: 'genres_that_have_15_or_fewer_tracks',
            label: get_translate_key('template.genres_that_have_15_or_fewer_tracks'),
            filters: lambda do |helper|
              [from_search_field('genre_ids', load_genre_by_number_tracks(15, false), helper)]
            end
          },
          {
            name: 'media_type_that_have_250_or_more_tracks',
            label: get_translate_key('template.media_type_that_have_250_or_more_tracks'),
            filters: lambda do |helper|
              [from_search_field('media_type_ids', load_media_type_by_number_tracks(250, true), helper)]
            end
          },
          {
            name: 'media_type_that_have_10_or_fewer_tracks',
            label: get_translate_key('template.media_type_that_have_10_or_fewer_tracks'),
            filters: lambda do |helper|
              [from_search_field('media_type_ids', load_media_type_by_number_tracks(10, false), helper)]
            end
          },
          {
            name: 'top_10_tracks_with_longest_duration',
            label: get_translate_key('template.top_10_tracks_with_longest_duration'),
            filters: lambda do |helper|
              [from_search_field('ids', load_tracks_by_durations(10, true), helper)]
            end
          },
          {
            name: 'top_10_tracks_with_shortest_duration',
            label: get_translate_key('template.top_10_tracks_with_shortest_duration'),
            filters: lambda do |helper|
              [from_search_field('ids', load_tracks_by_durations(10, false), helper)]
            end
          },
          {
            name: 'top_10_tracks_with_most_bytes',
            label: get_translate_key('template.top_10_tracks_with_most_bytes'),
            filters: lambda do |helper|
              [from_search_field('ids', load_tracks_by_bytes(10, true), helper)]
            end
          },
          {
            name: 'top_10_tracks_with_fewest_bytes',
            label: get_translate_key('template.top_10_tracks_with_fewest_bytes'),
            filters: lambda do |helper|
              [from_search_field('ids', load_tracks_by_bytes(10, false), helper)]
            end
          },
          {
            name: 'tracks_with_no_invoices',
            label: get_translate_key('template.tracks_with_no_invoices'),
            filters: [
              {
                name: 'has_invoices',
                value: false
              }
            ]
          },
          {
            name: 'tracks_with_no_composers',
            label: get_translate_key('template.tracks_with_no_composers'),
            filters: [
              {
                name: 'has_composers',
                value: false
              }
            ]
          },
          {
            name: 'tracks_by_composers_steve_harris_or_robert_plant', # Steve Harris or Robert Plant
            label: get_translate_key('template.tracks_by_composers_steve_harris_or_robert_plant'),
            filters: lambda do |helper|
              [
                from_search_field('composer', ['Steve Harris', 'Robert Plant'], helper)
              ]
            end
          }
        ] + base_template_fields
      end

      def model
        'Track'
      end

      def load_tracks_by_number_invoices(limit = 10, most_invoices_first = true)
        if most_invoices_first
          invoice_counts_by_track_id = ::Track.top_tracks_with_most_orders(limit)
        else
          invoice_counts_by_track_id = ::Track.top_tracks_with_fewest_orders(limit)
        end

        track_options = get_collection_by_model_ids(:track, invoice_counts_by_track_id.keys)
        track_options.each do |track_option|
          invoice_count = invoice_counts_by_track_id.find { |track_id, _| track_id == track_option.last }&.last
          track_option[0] = "#{track_option[0]} - #{pluralize(invoice_count, 'invoice')}"
        end

        track_options
      end

      def load_tracks_by_durations(limit = 10, longest_first = true)
        if longest_first
          durations_by_track_id = ::Track.top_tracks_with_longest_duration(limit)
        else
          durations_by_track_id = ::Track.top_tracks_with_shortest_duration(limit)
        end

        track_options = get_collection_by_model_ids(:track, durations_by_track_id.keys)
        track_options.each do |track_option|
          duration_milliseconds = durations_by_track_id.find { |track_id, _| track_id == track_option.last }&.last
          track_option[0] = "#{track_option[0]} - #{pluralize(duration_milliseconds, 'second')}"
        end

        track_options
      end

      def load_tracks_by_bytes(limit = 10, largest_first = true)
        if largest_first
          byte_counts_by_track_id = ::Track.top_tracks_with_most_bytes(limit)
        else
          byte_counts_by_track_id = ::Track.top_tracks_with_fewest_bytes(limit)
        end

        track_options = get_collection_by_model_ids(:track, byte_counts_by_track_id.keys)
        track_options.each do |track_option|
          byte_count = byte_counts_by_track_id.find { |track_id, _| track_id == track_option.last }&.last
          track_option[0] = "#{track_option[0]} - #{pluralize(byte_count, 'byte')}"
        end

        track_options
      end

      [:album, :genre, :media_type].each do |model|
        define_method("load_#{model}_by_number_tracks") do |track_count_threshold = 10, at_least_threshold = true|
          if at_least_threshold
            track_counts_by_association_id = ::Track.send("top_#{model}_ids_with_most_tracks", track_count_threshold)
          else
            track_counts_by_association_id = ::Track.send("top_#{model}_ids_with_fewest_tracks", track_count_threshold)
          end

          association_options = get_collection_by_model_ids(model, track_counts_by_association_id.keys)
          association_options.each do |association_option|
            track_count = track_counts_by_association_id.find { |association_id, _| association_id == association_option.last }&.last
            association_option[0] = "#{association_option[0]} - #{pluralize(track_count, 'track')}"
          end

          association_options
        end
      end
    end
  end
end
