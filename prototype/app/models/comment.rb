class Comment < ApplicationRecord
  belongs_to :incident, optional: true
  belongs_to :user, optional: true
  validates :content, presence: true
end
