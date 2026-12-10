require "csv"

# Original Chinook sample data; IDs preserve relationships.
module ChinookData
  def self.load!
    %w[Artist Album Employee Customer Genre Invoice MediaType Playlist Track PlaylistTrack InvoiceLine].each do |name|
      model = name.constantize
      path = File.join(__dir__, "data", "#{model.table_name}.csv")
      CSV.foreach(path, headers: true).each_slice(400) do |batch|
        rows = batch.map(&:to_h)
        rows.each { |row| anonymize_contact!(name, row) } if Rails.env.production?
        model.insert_all(rows, unique_by: :id, returning: false)
      end
    end
  end

  def self.anonymize_contact!(name, row)
    case name
    when "Customer", "Employee"
      row["email"] = "#{name.downcase}-#{row.fetch('id')}@example.invalid"
      row["address"] = "Demo address #{row.fetch('id')}"
      %w[phone fax postal_code].each { |field| row[field] = nil }
      row["company"] = nil if name == "Customer"
    when "Invoice"
      row["billing_address"] = "Demo address #{row.fetch('customer_id')}"
      row["billing_postal_code"] = nil
    end
  end

  private_class_method :anonymize_contact!
end
