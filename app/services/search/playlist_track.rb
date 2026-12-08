module Search
  class PlaylistTrack < Search::Base
    class << self
      def model
        'PlaylistTrack'
      end

      def search_fields
        [
          [
            get_translate_key('model_fields'),
            [
              related_ids(:playlist),
              related_ids(:track),
              {
                name: 'track_name',
                type: 'text_field',
                ransack_field_name: 'track_name_cont',
                label: get_translate_key('track_name')
              }
            ]
          ],
          base_timestamp_fields
        ]
      end

      def filter_templates
        base_template_fields
      end

      private

      def related_ids(resource)
        name = "#{resource}_ids"
        {
          name: name,
          type: 'remote_select_field',
          ransack_field_name: "#{resource}_id_in",
          label: get_translate_key(name),
          props: ->(helper) {
            {
              placeholder: get_translate_key(name),
              filter_url: helper.get_index_url_for_model(resource, format: :json)
            }
          }
        }
      end
    end
  end
end
