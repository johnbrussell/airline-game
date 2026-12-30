class Calculation::ResidentDemand
  include Islandable
  include Populatable

  def business_demand
    raw_demand(:business)
  end

  def leisure_demand
    raw_demand(:leisure)
  end

  private

    def business_demand_curve
      @business_demand_curve ||= Calculation::DemandCurve.new(:business)
    end

    def demand_curve(type)
      if type == :business
        business_demand_curve
      elsif type == :leisure
        leisure_demand_curve
      end
    end

    def income_multiplier
      [1, relative_income].min
    end

    def island_border_multiplier
      if domestic?
        1
      elsif same_country_group?
        1/2.0
      else
        1/33.0
      end
    end

    def island_multipler
      island_to_island? ? 2.0 : 1.0
    end

    def language_multiplier
      same_language? ? 1 : 1/3.0
    end

    def leisure_demand_curve
      @leisure_demand_curve ||= Calculation::DemandCurve.new(:leisure)
    end

    def mainland_border_multiplier
      if domestic?
        1
      elsif same_country_group?
        1/2.0
      else
        1/10.0
      end
    end

    def raw_demand(type)
      if origin_market == destination_market || between_rival_countries?
        0
      else
        (1 - percent_of_demand_from_isolation_surplus) * raw_demand_base(type) + percent_of_demand_from_isolation_surplus * raw_demand_island(type)
      end
    end

    def raw_demand_base(type)
      market_population / 100.0 * demand_curve(type).relative_demand(flight_distance) * mainland_border_multiplier * language_multiplier * income_multiplier
    end

    def raw_demand_island(type)
      market_population / 100.0 * demand_curve(type).relative_demand_island(flight_distance) * island_border_multiplier * language_multiplier * income_multiplier * island_multipler
    end
end
