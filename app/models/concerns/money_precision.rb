module MoneyPrecision
  extend ActiveSupport::Concern

  private

  def validate_money_precision(attribute)
    value = public_send("#{attribute}_before_type_cast")
    precise = value.is_a?(Numeric) ? value.round(2) == value : value.to_s.match?(/\A-?\d+(\.\d{1,2})?\z/)
    errors.add(attribute, "must have at most two decimal places") if value.present? && !precise
  end
end
