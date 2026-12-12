class ReportPolicy < ApplicationPolicy
  SOURCES = {
    overview: %w[invoices invoice_lines customers],
    sales: %w[invoices invoice_lines],
    customers: %w[customers invoices],
    music: %w[tracks albums artists genres media_types playlists playlist_tracks invoices invoice_lines],
    employees: %w[employees customers invoices]
  }.freeze

  def show?
    return user.admin? if record == :administration

    sources = SOURCES[record]
    sources.present? && user.has_permission?("reports.#{record}") &&
      sources.all? { |resource| user.has_permission?("#{resource}.read") }
  end

  def export?
    show? && user.has_permission?("reports.export")
  end
end
