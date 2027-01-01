module Demandable
  extend ActiveSupport::Concern

  HIGH_INCOME_BASELINE = 70000.0

  def initialize(origin, destination, current_date, opts = {})
    @origin = origin
    @destination = destination
    @current_date = current_date

    opts.each do |opt, value|
      self.instance_variable_set("@#{opt}".to_sym, value)
    end
  end

  private

    def between_rival_countries?
      if !defined?(@between_rival_countries)
        @between_rival_countries = RivalCountryGroup.rivals?(origin_market.country_group, destination_market.country_group)
      end
      @between_rival_countries
    end

    def destination_market
      @destination_market ||= @destination.market
    end

    def domestic?
      (origin_market.territory_of || origin_market.country) == (destination_market.territory_of || destination_market.country)
    end

    def flight_distance
      @flight_distance ||= Calculation::Distance.between_airports(@origin, @destination)
    end

    def has_island
      origin_market.is_island || destination_market.is_island
    end

    def island_exception_exists?
      if !defined?(@island_exception_exists)
        @island_exception_exists = has_island && IslandException.excepted?(origin_market, destination_market)
      end
      @island_exception_exists
    end

    def isolation_demand
      @isolation_demand ||= origin_market.isolation_demand(@current_date)
    end

    def origin_market
      @origin_market ||= @origin.market
    end

    def percent_of_demand_from_isolation_surplus
      if island_exception_exists?
        0
      else
        isolation_demand / (isolation_demand + 0.01).to_f
      end
    end

    def relative_income
      destination_market.income / origin_market.income.to_f
    end

    def richness
      [origin_market.income / HIGH_INCOME_BASELINE, 1].min
    end

    def same_country_group?
      origin_market.country_group == destination_market.country_group
    end

    def same_language?
      origin_market.language == destination_market.language
    end
end
