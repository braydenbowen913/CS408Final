class Goal < ApplicationRecord
  belongs_to :user
  CATEGORIES = %w[fitness financial academic personal].freeze
  normalizes :title, :unit, with: ->(value) { value.strip }
  validates :title, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 20_000 }
  validates :unit, presence: true, length: { maximum: 40 }
  validates :category, inclusion: { in: CATEGORIES }
  validates :starting_value, :current_value, :target_value,
            numericality: { greater_than: -1_000_000_000_000, less_than: 1_000_000_000_000 }
  validate :valid_measurements
  before_save :calculate_completion

  def progress_percentage
    return 0 unless starting_value && current_value && target_value && starting_value != target_value

    percentage = [[(current_value - starting_value) / (target_value - starting_value) * 100, 0].max, 100].min.round(1)
    (reached_target? ? percentage : [percentage, 99.9].min).to_f
  end

  def reached_target?
    return false unless starting_value && current_value && target_value && starting_value != target_value

    target_value > starting_value ? current_value >= target_value : current_value <= target_value
  end

  def status
    return "Completed" if reached_target?
    return "Overdue" if deadline && deadline < Date.current

    "In progress"
  end

  private

  def calculate_completion
    self.completed = reached_target?
  end

  def valid_measurements
    errors.add(:deadline, "must be a valid date") if deadline_before_type_cast.present? && deadline.nil?
    errors.add(:target_value, "must differ from the starting value") if starting_value && starting_value == target_value
    [:starting_value, :current_value, :target_value].each do |field|
      raw = public_send("#{field}_before_type_cast")
      next if raw.blank?

      begin
        value = BigDecimal(raw.to_s)
        errors.add(field, "must have at most two decimal places") if value.finite? && value != value.round(2)
      rescue ArgumentError
        errors.add(field, "must be a number")
      end
    end
  end
end
