class User < ApplicationRecord
  has_secure_password

  enum :role, { responder: 'responder', admin: 'admin' }, default: 'responder'

  has_many :comments, dependent: :destroy

  before_validation :set_default_role, on: :create
  before_validation :generate_api_key, on: :create

  validates :role, inclusion: { in: %w[responder admin] }

  def admin?
    role == 'admin'
  end

  def responder?
    role == 'responder'
  end

  def can_manage_suppression_rules?
    admin?
  end

  def display_name
    name.presence || email&.split('@')&.first&.titleize || 'system'
  end

  private

  def set_default_role
    self.role = 'responder' if role.blank?
    self.email ||= "user_#{SecureRandom.hex(4)}@ops.local"
  end

  def generate_api_key
    self.api_key = Digest::SHA256.hexdigest([id, Time.current.to_i, SecureRandom.hex(8)].join(':')) if api_key.blank?
  end
end
