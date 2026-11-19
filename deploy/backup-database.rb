# Run with `rails runner` under the production service environment. Resolve the
# same database connection Rails uses without printing credentials or a URL.
raise "Production environment required" unless Rails.env.production?
config = ActiveRecord::Base.connection_db_config.configuration_hash
backup_path = ENV.fetch("NEXUS_DATABASE_BACKUP")
connection_env = {
  "PGHOST" => config[:host], "PGPORT" => config[:port]&.to_s,
  "PGUSER" => config[:username], "PGPASSWORD" => config[:password],
  "PGSSLMODE" => config[:sslmode], "PGSSLCERT" => config[:sslcert],
  "PGSSLKEY" => config[:sslkey], "PGSSLROOTCERT" => config[:sslrootcert]
}.compact.transform_values(&:to_s)
raise "Database dump failed" unless system(connection_env, "pg_dump", "--format=custom", "--file=#{backup_path}", "--dbname=#{config.fetch(:database)}")
raise "Database dump is empty" unless File.size?(backup_path)
File.chmod(0o600, backup_path)
puts "Production database backup saved."
