module BulkActions
  class DeletionPlan
    # Only ownership and incoming foreign keys, never read-only through associations.
    DEPENDENCIES = {
      Artist => { Album => :artist_id },
      Album => { Track => :album_id },
      Genre => { Track => :genre_id },
      MediaType => { Track => :media_type_id },
      Track => { InvoiceLine => :track_id, PlaylistTrack => :track_id },
      Playlist => { PlaylistTrack => :playlist_id },
      Customer => { Invoice => :customer_id },
      Invoice => { InvoiceLine => :invoice_id }
    }.freeze

    attr_reader :groups, :blockers

    def initialize(model, records)
      @groups = {}
      @blockers = {}
      collect(model, records.map(&:id))
      return unless model == Employee && records.any?

      ids = @groups.fetch(Employee)
      @blockers[Customer] = Customer.where(support_rep_id: ids).count
      @blockers[Employee] = Employee.where(reports_to: ids).where.not(id: ids).count
      @blockers.reject! { |_resource, count| count.zero? }
    end

    def dependent?
      groups.size > 1
    end

    def total
      groups.values.sum(&:size)
    end

    def allowed?(user)
      groups.keys.all? { |resource| Pundit.policy!(user, resource).bulk_destroy? }
    end

    def token(user)
      verifier.generate(fingerprint(user), purpose: :bulk_delete, expires_in: 30.minutes)
    end

    def confirmed?(user, token)
      verifier.verified(token.to_s, purpose: :bulk_delete) == fingerprint(user)
    end

    def destroy!
      groups.to_a.reverse_each do |resource, ids|
        resource.where(id: ids).order(:id).each(&:destroy!)
      end
    end

    private

    def collect(resource, ids)
      return if ids.empty?

      @groups[resource] = ids.uniq.sort
      DEPENDENCIES.fetch(resource, {}).each do |child, column|
        collect(child, child.where(column => ids).pluck(:id))
      end
    end

    def fingerprint(user)
      Digest::SHA256.hexdigest([user.id, user.authenticatable_salt, groups.map { |resource, ids| [resource.name, ids] }].to_json)
    end

    def verifier
      Rails.application.message_verifier(:bulk_deletion_plan)
    end
  end
end
