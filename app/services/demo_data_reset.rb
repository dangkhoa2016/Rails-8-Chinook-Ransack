class DemoDataReset
  # Delete children before parents. The existing SQLite FTS triggers maintain the index.
  DELETE_ORDER = %w[InvoiceLine PlaylistTrack Invoice Customer Track Album Artist Genre MediaType Playlist Employee].freeze

  def self.enabled?
    ENV["CHINOOK_DEMO_RESET"] == "1"
  end

  def self.call(actor:)
    raise Pundit::NotAuthorizedError unless enabled? && actor.has_permission?("demo_data.reset")

    require Rails.root.join("db/chinook_data").to_s
    ApplicationRecord.transaction do
      DELETE_ORDER.each { |name| name.constantize.delete_all }
      ChinookData.load!
      AuditEvent.create!(user: actor, action: "reset", resource_type: "ChinookData", resource_id: 0,
        changed_fields: WorkspaceCatalog::RESOURCES)
    end
    WorkspaceCatalog.models.each_value { |model| model.expire_cache! if model.respond_to?(:expire_cache!) }
  end
end
