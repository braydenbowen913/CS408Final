class CreateFinanceTracking < ActiveRecord::Migration[7.2]
  def change
    create_table :financial_accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :account_type, null: false
      t.decimal :opening_balance, precision: 12, scale: 2, null: false, default: 0
      t.timestamps
    end
    add_index :financial_accounts, [:user_id, :name], unique: true

    create_table :transaction_categories do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end
    add_index :transaction_categories, [:user_id, :name], unique: true

    create_table :transactions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :financial_account, null: false, foreign_key: true
      t.references :transaction_category, foreign_key: { on_delete: :nullify }
      t.string :description, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :transaction_type, null: false
      t.date :transaction_date, null: false
      t.timestamps
    end
    add_index :transactions, [:user_id, :transaction_date]
    add_check_constraint :transactions, "amount > 0", name: "transactions_positive_amount"
    add_check_constraint :transactions, "transaction_type IN ('income', 'expense')", name: "transactions_valid_type"
  end
end
