# The associations and column names are fixed here; user input is always quoted
# through Active Record. Every branch starts from the signed-in user's records.
class WorkspaceSearch
  TYPES = {
    "notes" => ["Notes", :notes, "title", %w[title content]],
    "folders" => ["Folders", :folders, "name", %w[name]],
    "categories" => ["Note categories", :categories, "name", %w[name]],
    "workouts" => ["Workouts", :workouts, "name", %w[name notes]],
    "exercises" => ["Exercises", :exercises, "name", %w[name description muscle_group]],
    "accounts" => ["Financial accounts", :financial_accounts, "name", %w[name account_type]],
    "transactions" => ["Transactions", :financial_transactions, "description", %w[description transaction_type]],
    "transaction_categories" => ["Transaction categories", :transaction_categories, "name", %w[name]],
    "goals" => ["Goals", :goals, "title", %w[title description category unit]]
  }.freeze
  PER_PAGE = 20

  def initialize(user, query:, type: "all")
    raise ArgumentError, "Unknown search type" unless type == "all" || TYPES.key?(type)

    @connection = ApplicationRecord.connection
    pattern = "%#{ApplicationRecord.sanitize_sql_like(query)}%"
    selected = type == "all" ? TYPES : TYPES.slice(type)
    @sql = selected.map do |kind, (_, association, title, fields)|
      records = user.public_send(association)
      table = @connection.quote_table_name(records.klass.table_name)
      columns = fields.map { |field| "#{table}.#{@connection.quote_column_name(field)}" }
      records = records.where(columns.map { |column| "#{column} ILIKE :pattern" }.join(" OR "), pattern: pattern) if query.present?
      records.select("#{table}.id, #{@connection.quote(kind)} AS kind, #{table}.#{@connection.quote_column_name(title)} AS title, LEFT(CONCAT_WS(' · ', #{columns.join(', ')}), 240) AS excerpt, #{table}.updated_at").to_sql
    end.join(" UNION ALL ")
  end

  def total
    @connection.select_value("SELECT COUNT(*) FROM (#{@sql}) workspace_results").to_i
  end

  def results(page:)
    offset = (page - 1) * PER_PAGE
    @connection.select_all("SELECT * FROM (#{@sql}) workspace_results ORDER BY updated_at DESC, kind ASC, id DESC LIMIT #{PER_PAGE} OFFSET #{Integer(offset)}").to_a
  end
end
