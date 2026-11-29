require "csv"

# Load the original sample rows in dependency order.
%w[Artist Album Employee Customer Genre Invoice MediaType Playlist Track PlaylistTrack InvoiceLine].each do |name|
  model = name.constantize
  path = File.join(__dir__, "data", "#{model.table_name}.csv")
  model.create!(CSV.read(path, headers: true).map { |row| row.to_h.except("id") })
end
