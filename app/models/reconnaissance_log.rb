class ReconnaissanceLog < ApplicationRecord
  validates :query, presence: true
end
