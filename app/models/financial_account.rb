class FinancialAccount < ApplicationRecord
  include MoneyPrecision
  ACCOUNT_TYPES = %w[checking savings credit cash investment other].freeze

  belongs_to :user
  has_many :financial_transactions, dependent: :destroy
  normalizes :name, with: ->(name) { name.strip }
  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { scope: :user_id }
  validates :account_type, inclusion: { in: ACCOUNT_TYPES }
  validates :opening_balance, numericality: { greater_than: -10_000_000_000, less_than: 10_000_000_000 }
  validate -> { validate_money_precision(:opening_balance) }

  def current_balance
    opening_balance + financial_transactions.net_amount
  end
end
