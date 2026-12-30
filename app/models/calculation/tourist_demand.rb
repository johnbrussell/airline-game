class Calculation::TouristDemand
  include Islandable
  include Populatable

  TOURIST_INCOME_BASELINE = 70000.0

  def demand
    if origin_market == destination_market || between_rival_countries?
      0
    else
      market_population / 100.0 * distance_demand * border_multiplier * language_multiplier * income_multiplier * island_multiplier
    end
  end

  private

    def border_multiplier
      if domestic?
        1
      elsif same_country_group?
        2/3.0
      else
        1/3.0
      end
    end

    def demand_curve
      @demand_curve ||= Calculation::DemandCurve.new(:leisure)
    end

    def distance_demand
      if origin_market.is_island  && !island_exception_exists?
        demand_curve.relative_demand_declining_isolated(flight_distance)
      else
        demand_curve.relative_demand(flight_distance)
      end
    end

    def income_multiplier
      destination_market.income / TOURIST_INCOME_BASELINE
    end

    def island_multiplier
      island_to_island? ? island_to_island_multiplier : 1
    end

    def island_to_island_multiplier
      if domestic?
        3
      elsif same_country_group?
        1.5
      else
        1
      end
    end

    def language_multiplier
      same_language? ? 1 : 3/4.0
    end
end
