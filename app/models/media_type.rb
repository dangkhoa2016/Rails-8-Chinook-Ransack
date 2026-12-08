class MediaType < ApplicationRecord
  include Auditable
  include Cacheable
  has_many :tracks
  has_many :albums, through: :tracks, source: :album
  has_many :artists, through: :albums
  has_many :genres, through: :tracks, source: :genre
  has_many :invoice_lines, through: :tracks
  has_many :invoices, through: :invoice_lines
  has_many :customers, through: :invoices
  has_many :playlist_tracks, through: :tracks
  has_many :playlists, through: :playlist_tracks
  has_many :support_reps, through: :customers

  attr_accessor :tracks_count

  validates :name, presence: true


  scope :with_tracks_count_in_range, -> (min_value, max_value = nil) {
    with_association_count_in_range(:tracks, min_value, max_value,
      matching: Track.media_type_ids_by_track_count_range(min_value, max_value))
  }

  scope :has_tracks, -> (has_tracks = true) {
    sub_query = Track.select('1').where('tracks.media_type_id = media_types.id')
    if has_tracks
      where('EXISTS (?)', sub_query)
    else
      where.not('EXISTS (?)', sub_query)
    end
  }


  def to_s
    name
  end

  def display_tracks_count
    tracks_count || tracks.count
  end


  class << self

    def display_columns
      [
        'id',
        {
          field: 'name',
          only_in_form: true
        },
        'display_tracks_count', 'created_at', 'updated_at'
      ]
    end

    def ransackable_attributes(_auth_object = nil)
      ['id', 'name', 'created_at', 'updated_at']
    end

    def ransackable_associations(_auth_object = nil)
      ['tracks', 'albums', 'artists', 'genres', 'invoice_lines', 'invoices', 'customers', 'playlist_tracks', 'playlists', 'support_reps']
    end

    def media_type_ids_with_most_tracks(has_more_than_tracks = 5)
      Track.group(:media_type_id)
           .having('COUNT(id) >= ?', has_more_than_tracks.to_i)
           .order('COUNT(id) DESC')
           .count('id')
    end

    def first_of_media_type_ids_with_most_tracks(has_more_than_tracks = 5)
      media_type_ids_with_most_tracks(has_more_than_tracks).keys.first
    end

    def last_of_media_type_ids_with_most_tracks(has_more_than_tracks = 5)
      media_type_ids_with_most_tracks(has_more_than_tracks).keys.last
    end


    def media_type_ids_with_fewest_tracks(has_fewer_than_tracks = 5)
      Track.group(:media_type_id)
           .having('COUNT(id) <= ?', has_fewer_than_tracks.to_i)
           .order('COUNT(id) DESC')
           .count('id')
    end

    def first_of_media_type_ids_with_fewest_tracks(has_more_than_tracks = 5)
      media_type_ids_with_fewest_tracks(has_more_than_tracks).keys.first
    end

    def last_of_media_type_ids_with_fewest_tracks(has_more_than_tracks = 5)
      media_type_ids_with_fewest_tracks(has_more_than_tracks).keys.last
    end
  end
end
