module WorkspaceCatalog
  RESOURCES = %w[albums artists tracks genres media_types playlists playlist_tracks customers employees invoices invoice_lines].freeze

  def self.models
    RESOURCES.index_with { |resource| resource.classify.constantize }
  end
end
