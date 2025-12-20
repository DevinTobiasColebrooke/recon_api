class WebDocument < ApplicationRecord
  has_neighbors :embedding
  validates :url, presence: true, uniqueness: true
end
