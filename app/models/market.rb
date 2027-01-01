class Market < ApplicationRecord
  validates :name, presence: true
  validates :country, presence: true
  validates :country_group, presence: true
  validates :income, presence: true
  validates :income, numericality: { greater_than: 0 }
  validates :is_national_capital, :inclusion => { :in => [true, false] }
  validates :is_island, :inclusion => { :in => [true, false] }
  validates :language, presence: true

  validates_uniqueness_of :name

  has_many :populations
  has_many :tourists, class_name: "Tourists"
  has_many :airports

  def is_territory?
    territory_of.present?
  end

  def isolation_demand(date)
    Calculation::MarketDollars.new(airports.first, date, self).island_component
  end

  def shared_catchment
    100 - airports.map(&:exclusive_catchment).sum
  end
end
