class CreateGoals < ActiveRecord::Migration[7.2]
  def change
    create_table :goals do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.string :category, null: false
      t.decimal :starting_value, precision: 14, scale: 2, null: false
      t.decimal :current_value, precision: 14, scale: 2, null: false
      t.decimal :target_value, precision: 14, scale: 2, null: false
      t.string :unit, null: false
      t.date :deadline
      t.boolean :completed, default: false, null: false
      t.timestamps
    end
    add_check_constraint :goals, "starting_value <> target_value", name: "goals_distinct_target"
    add_check_constraint :goals, "category IN ('fitness', 'financial', 'academic', 'personal')", name: "goals_valid_category"
  end
end
