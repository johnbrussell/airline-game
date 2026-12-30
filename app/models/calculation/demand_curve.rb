class Calculation::DemandCurve
  SHORT_CONSTANTS = { :business => 1.3223140496, :leisure => 1.5625 }
  SHORT_EXPONENTS = { :business => 2, :leisure => 3 }
  SHORT_SIGNIFICANCES = { :business => 10 ** -3, :leisure => 10 ** -6 }
  SHORT_THRESHOLD_DISTANCES = { :business => 275, :leisure => 400 }
  LONG_THRESHOLD_DISTANCES = { :business => 400, :leisure => 600 }
  MAX_ISOLATION_DEMAND_BOOST = 10

  def initialize(curve_type)
    @curve_type = curve_type
  end

  def relative_demand(distance)
    if distance < short_threshold_distance
      short(distance)
    elsif distance > long_threshold_distance
      long(distance)
    else
      moderate
    end
  end

  def relative_demand_declining_isolated(distance)
    [
      long(distance),
      relative_flat_demand_isolated(distance)
    ].min
  end

  def relative_demand_island(distance)
    [
      (short_threshold_distance / distance.to_f) ** 2,
      short_threshold_distance / distance.to_f,
      (distance * 10) / short_threshold_distance * (MAX_ISOLATION_DEMAND_BOOST - 1) + 1,
    ].min * 100
  end

  def relative_flat_demand(distance)
    if distance < short_threshold_distance
      short(distance)
    else
      moderate
    end
  end

  def relative_flat_demand_isolated(distance)
    [
      moderate / 100.0,
      (distance * 10) / short_threshold_distance,
    ].min * 100
  end

  private

    def long(distance)
      long_threshold_distance * 100 / distance
    end

    def long_threshold_distance
      @long_threshold_distance ||= LONG_THRESHOLD_DISTANCES.fetch(@curve_type)
    end

    def moderate
      100
    end

    def short(distance)
      short_constant * (distance ** short_exponent) * short_significance
    end

    def short_constant
      @short_constant ||= SHORT_CONSTANTS.fetch(@curve_type)
    end

    def short_exponent
      @short_exponent ||= SHORT_EXPONENTS.fetch(@curve_type)
    end

    def short_significance
      @short_significance ||= SHORT_SIGNIFICANCES.fetch(@curve_type)
    end

    def short_threshold_distance
      @short_threshold_distance ||= SHORT_THRESHOLD_DISTANCES.fetch(@curve_type)
    end
end
