Rails.application.configure do
  # Keep request/error logs while preventing SQL debug logs from recording
  # private note contents, financial details, or literal search expressions.
  config.log_level = :info
end
