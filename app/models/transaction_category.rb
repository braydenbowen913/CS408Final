class TransactionCategory < ApplicationRecord
  belongs_to :user
  has_many :financial_transactions, dependent: :nullify
  normalizes :name, with: ->(name) { name.strip }
  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :user_id }
end
