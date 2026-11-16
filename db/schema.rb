# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_11_15_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "categories", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_categories_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_categories_on_user_id"
  end

  create_table "exercise_sets", force: :cascade do |t|
    t.bigint "workout_exercise_id", null: false
    t.integer "set_number", null: false
    t.integer "repetitions", null: false
    t.decimal "weight", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workout_exercise_id"], name: "index_exercise_sets_on_workout_exercise_id"
    t.check_constraint "set_number > 0 AND repetitions > 0 AND weight >= 0::numeric", name: "exercise_sets_valid_values"
  end

  create_table "exercises", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "muscle_group"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_exercises_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_exercises_on_user_id"
  end

  create_table "financial_accounts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "account_type", null: false
    t.decimal "opening_balance", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_financial_accounts_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_financial_accounts_on_user_id"
  end

  create_table "folders", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_folders_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_folders_on_user_id"
  end

  create_table "goals", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "description"
    t.string "category", null: false
    t.decimal "starting_value", precision: 14, scale: 2, null: false
    t.decimal "current_value", precision: 14, scale: 2, null: false
    t.decimal "target_value", precision: 14, scale: 2, null: false
    t.string "unit", null: false
    t.date "deadline"
    t.boolean "completed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_goals_on_user_id"
    t.check_constraint "category::text = ANY (ARRAY['fitness'::character varying, 'financial'::character varying, 'academic'::character varying, 'personal'::character varying]::text[])", name: "goals_valid_category"
    t.check_constraint "starting_value <> target_value", name: "goals_distinct_target"
  end

  create_table "notes", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "folder_id"
    t.bigint "category_id"
    t.string "title", null: false
    t.text "content", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_notes_on_category_id"
    t.index ["folder_id"], name: "index_notes_on_folder_id"
    t.index ["user_id", "updated_at"], name: "index_notes_on_user_id_and_updated_at"
    t.index ["user_id"], name: "index_notes_on_user_id"
  end

  create_table "transaction_categories", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "name"], name: "index_transaction_categories_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_transaction_categories_on_user_id"
  end

  create_table "transactions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "financial_account_id", null: false
    t.bigint "transaction_category_id"
    t.string "description", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "transaction_type", null: false
    t.date "transaction_date", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["financial_account_id"], name: "index_transactions_on_financial_account_id"
    t.index ["transaction_category_id"], name: "index_transactions_on_transaction_category_id"
    t.index ["user_id", "transaction_date"], name: "index_transactions_on_user_id_and_transaction_date"
    t.index ["user_id"], name: "index_transactions_on_user_id"
    t.check_constraint "amount > 0::numeric", name: "transactions_positive_amount"
    t.check_constraint "transaction_type::text = ANY (ARRAY['income'::character varying, 'expense'::character varying]::text[])", name: "transactions_valid_type"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "username", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  create_table "workout_exercises", force: :cascade do |t|
    t.bigint "workout_id", null: false
    t.bigint "exercise_id", null: false
    t.integer "exercise_order", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["exercise_id"], name: "index_workout_exercises_on_exercise_id"
    t.index ["workout_id"], name: "index_workout_exercises_on_workout_id"
    t.check_constraint "exercise_order > 0", name: "workout_exercises_valid_order"
  end

  create_table "workouts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.date "workout_date", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "workout_date"], name: "index_workouts_on_user_id_and_workout_date"
    t.index ["user_id"], name: "index_workouts_on_user_id"
  end

  add_foreign_key "categories", "users"
  add_foreign_key "exercise_sets", "workout_exercises"
  add_foreign_key "exercises", "users"
  add_foreign_key "financial_accounts", "users"
  add_foreign_key "folders", "users"
  add_foreign_key "goals", "users"
  add_foreign_key "notes", "categories", on_delete: :nullify
  add_foreign_key "notes", "folders", on_delete: :nullify
  add_foreign_key "notes", "users"
  add_foreign_key "transaction_categories", "users"
  add_foreign_key "transactions", "financial_accounts"
  add_foreign_key "transactions", "transaction_categories", on_delete: :nullify
  add_foreign_key "transactions", "users"
  add_foreign_key "workout_exercises", "exercises"
  add_foreign_key "workout_exercises", "workouts"
  add_foreign_key "workouts", "users"
end
