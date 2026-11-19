module SearchHelper
  def search_result_path(result)
    id = result.fetch("id")
    case result.fetch("kind")
    when "notes" then note_path(id)
    when "folders" then edit_folder_path(id)
    when "categories" then edit_category_path(id)
    when "workouts" then workout_path(id)
    when "exercises" then edit_exercise_path(id)
    when "accounts" then financial_account_path(id)
    when "transactions" then financial_transaction_path(id)
    when "transaction_categories" then edit_transaction_category_path(id)
    when "goals" then goal_path(id)
    end
  end
end
