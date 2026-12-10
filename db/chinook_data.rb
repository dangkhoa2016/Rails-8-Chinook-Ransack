require "csv"

# Original Chinook sample data; IDs preserve relationships.
module ChinookData
  def self.load!
    %w[Artist Album Employee Customer Genre Invoice MediaType Playlist Track PlaylistTrack InvoiceLine].each do |name|
      model = name.constantize
      path = File.join(__dir__, "data", "#{model.table_name}.csv")
      CSV.foreach(path, headers: true).each_slice(400) do |batch|
        model.insert_all(batch.map(&:to_h), unique_by: :id, returning: false)
      end
    end
  end
end
