# Use a descriptive model name for the specification's transactions table.
class FinancialTransaction < ApplicationRecord
  self.table_name = "transactions"
  include MoneyPrecision
  TYPES = %w[income expense].freeze

  belongs_to :user
  belongs_to :financial_account
  belongs_to :transaction_category, optional: true
  normalizes :description, with: ->(description) { description.strip }
  validates :description, presence: true, length: { maximum: 500 }
  validates :amount, numericality: { greater_than: 0, less_than: 10_000_000_000 }
  validates :transaction_type, inclusion: { in: TYPES }
  validates :transaction_date, presence: true
  validate -> { validate_money_precision(:amount) }
  validate :associations_belong_to_owner

  scope :recent_first, -> { order(transaction_date: :desc, id: :desc) }

  def self.net_amount
    sum(Arel.sql("CASE WHEN transaction_type = 'income' THEN amount ELSE -amount END"))
  end

  private

  def associations_belong_to_owner
    [:financial_account, :transaction_category].each do |association|
      record = public_send(association)
      if public_send("#{association}_id").present? && (!record || record.user_id != user_id)
        errors.add(association, "must belong to your workspace")
      end
    end
  end
end
