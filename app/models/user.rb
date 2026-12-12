class User < ApplicationRecord
  has_many :saved_views, dependent: :destroy

  belongs_to :access_role, class_name: "Role", foreign_key: :role, primary_key: :key, inverse_of: :users, optional: true

  validate :retain_administrator, on: :update
  before_update :enforce_administrator_retention
  before_update :rotate_session_revision, if: :access_changed?
  before_destroy :prevent_last_admin_removal, prepend: true

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :trackable, :lockable

  validates :role, inclusion: { in: ->(_) { Role.pluck(:key) } }
  validates :name, presence: true, length: { maximum: 100 }

  def self.self_registration_enabled?
    ENV.fetch("CHINOOK_ALLOW_REGISTRATION", Rails.env.production? ? "0" : "1") == "1"
  end

  def admin?
    role == "admin"
  end

  def user?
    role == "user"
  end

  def has_permission?(key)
    return false unless Permission::KEYS.include?(key)
    return true if admin? || Permission::PUBLIC_KEYS.include?(key)
    return false unless Permission::WRITE_KEYS.include?(key)

    access_role&.allows?(key) || false
  end

  def last_active_administrator?
    return false unless persisted? && User.where(id: id, role: "admin").exists?

    others = User.where(role: "admin").where.not(id: id)
    available = others.where(locked_at: nil)
    if self.class.unlock_strategy_enabled?(:time)
      available = available.or(others.where("locked_at < ?", self.class.unlock_in.ago))
    end
    !available.exists?
  end

  # Devise uses this salt for both session and remember-cookie serialization.
  def authenticatable_salt
    "#{super}:#{session_revision}"
  end

  def serializable_hash(options = nil)
    super((options || {}).merge(except: Array(options&.dig(:except)) + [:session_revision]))
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[name email role locked_at last_sign_in_at created_at]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  def display_name
    name.presence || email
  end

  private

  def retain_administrator
    return true unless will_save_change_to_role? && role != "admin" && last_active_administrator?

    errors.add(:role, I18n.t("administration.last_admin"))
    false
  end

  # Recheck inside the write transaction even when validation is skipped.
  def enforce_administrator_retention
    throw :abort unless retain_administrator
  end

  def access_changed?
    will_save_change_to_role? || will_save_change_to_locked_at?
  end

  def rotate_session_revision
    self.session_revision = SecureRandom.hex(16)
  end

  def prevent_last_admin_removal
    return unless last_active_administrator?

    errors.add(:base, I18n.t("administration.last_admin"))
    throw :abort
  end
end
