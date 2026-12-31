class Calculation::GovernmentDemand
  include Populatable

  def demand
    if origin_market == destination_market || !origin_market.is_national_capital || between_rival_countries?
      0
    else
      market_population / 100.0 * distance_demand * border_multiplier * language_multiplier * income_multiplier * capital_multiplier * distance_wealth_multiplier
    end
  end

  private

    def border_multiplier
      if domestic?
        1
      elsif same_country_group?
        1 / 33.0
      else
        1/100.0
      end
    end

    def capital_multiplier
      if destination_market.is_national_capital
        20
      else
        1
      end
    end

    def demand_curve
      @demand_curve ||= Calculation::DemandCurve.new(:business)
    end

    def distance_demand
      if domestic?
        distance_demand_domestic
      else
        distance_demand_international(flight_distance)
      end
    end

    def distance_demand_domestic
      if origin_market.is_island && !island_exception_exists?
        demand_curve.relative_flat_demand_isolated(flight_distance)
      else
        demand_curve.relative_flat_demand(flight_distance)
      end
    end

    def distance_demand_international(distance)
      if origin_market.is_island && !island_exception_exists?
        demand_curve.relative_demand_declining_isolated(distance)
      else
        demand_curve.relative_demand(distance)
      end
    end

    def distance_wealth_multiplier
      if domestic?
        1
      else
        distance_wealth_multiplier_international
      end
    end

    def distance_wealth_multiplier_international
      [
        distance_demand_international(Calculation::DemandCurve::LONG_THRESHOLD_DISTANCES.fetch(:business) + [0, flight_distance - Calculation::DemandCurve::LONG_THRESHOLD_DISTANCES.fetch(:business)].max / richness.to_f) / distance_demand_international(flight_distance),
        1,
      ].min
    end

    def income_multiplier
      if domestic?
        1
      else
        [1, relative_income ** 3].min
      end
    end

    def language_multiplier
      1
    end
end
