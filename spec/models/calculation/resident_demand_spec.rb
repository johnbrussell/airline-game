require "rails_helper"

RSpec.describe Calculation::ResidentDemand do
  let(:population_1) {
    Population.new(
      year: 2020,
      population: 2000,
    )
  }
  let(:tourists_1) {
    Tourists.new(
      year: 2020,
      volume: 100,
    )
  }
  let(:airport_1) {
    Airport.new(
      latitude: 6.9851,
      longitude: 158.209,
      iata: "PNI",
      elevation: 10,
      runway: 6000,
      exclusive_catchment: 0.1,
      start_gates: 1,
      easy_gates: 1,
    )
  }
  let(:population_2) {
    Population.new(
      year: 2020,
      population: 1000,
    )
  }
  let(:tourists_2) {
    Tourists.new(
      year: 2020,
      volume: 200,
    )
  }
  let(:airport_2) {
    Airport.new(
      latitude: 5.35698,
      longitude: 162.957993,
      iata: "KSA",
      elevation: 10,
      runway: 6000,
      exclusive_catchment: 0.1,
      start_gates: 1,
      easy_gates: 1,
    )
  }
  let(:population_3) {
    Population.new(
      year: 2020,
      population: 3000,
    )
  }
  let(:tourists_3) {
    Tourists.new(
      year: 2020,
      volume: 300,
    )
  }
  let(:airport_3a) {
    Airport.new(
      latitude: 5.35698,
      longitude: 162.957993,
      iata: "KSA2",
      elevation: 10,
      runway: 6000,
      exclusive_catchment: 0.1,
      start_gates: 1,
      easy_gates: 1,
    )
  }
  let(:airport_3b) {
    Airport.new(
      latitude: 6,
      longitude: 164,
      iata: "southwest of KWA",
      elevation: 10,
      runway: 6000,
      exclusive_catchment: 0.1,
      start_gates: 1,
      easy_gates: 1,
    )
  }
  let(:population_4) {
    Population.new(
      year: 2020,
      population: 3000,
    )
  }
  let(:tourists_4) {
    Tourists.new(
      year: 2020,
      volume: 300,
    )
  }
  let(:airport_4) {
    Airport.new(
      latitude: 6,
      longitude: 164,
      iata: "YAP",
      elevation: 10,
      runway: 6000,
      exclusive_catchment: 0.1,
      start_gates: 1,
      easy_gates: 1,
    )
  }
  let(:inertia_route_service) { instance_double(Calculation::InertiaRouteService, flight_cost: 10000) }
  let(:market_dollars) { instance_double(Calculation::MarketDollars, island_component: 0.01) }
  let(:market_dollars_mainland) { instance_double(Calculation::MarketDollars, island_component: 0) }

  before(:each) do
    Market.new(
      name: "Pohnpei",
      is_island: true,
      country: "Micronesia",
      country_group: "United States",
      income: 100,
      airports: [airport_1],
      populations: [population_1],
      tourists: [tourists_1],
      language: "English",
    ).save!
    Market.new(
      name: "Micronesia",
      is_island: true,
      country: "Micronesia",
      country_group: "United States",
      income: 100,
      airports: [airport_3a, airport_3b],
      populations: [population_3],
      tourists: [tourists_3],
      language: "English",
    ).save!
    Market.new(
      name: "Kosrae",
      is_island: true,
      country: "Micronesia",
      country_group: "United States",
      income: 100,
      airports: [airport_2],
      populations: [population_2],
      tourists: [tourists_2],
      language: "English",
    ).save!
    Market.new(
      name: "Yap",
      is_island: true,
      country: "Micronesia",
      country_group: "United States",
      income: 100,
      airports: [airport_4],
      populations: [population_4],
      tourists: [tourists_4],
      language: "English",
    ).save!
    allow(Calculation::InertiaRouteService).to receive(:new).and_return(inertia_route_service)
  end

  context "demand" do
    it "is zero when origin and destination market are the same" do
      micronesia = Market.find_by!(name: "Micronesia")

      actual_business = Calculation::ResidentDemand.new(micronesia.airports.first, micronesia.airports.last, Date.today).business_demand
      actual_leisure = Calculation::ResidentDemand.new(micronesia.airports.first, micronesia.airports.last, Date.today).leisure_demand
      expected = 0

      assert actual_business == expected
      assert actual_leisure == expected
    end

    it "is zero when the origin and destination markets are rivals" do
      micronesia = Market.find_by!(name: "Micronesia")
      kosrae = Market.find_by!(name: "Kosrae")
      kosrae.update!(country_group: "Federated States of Micronesia")
      RivalCountryGroup.create!(country_one: kosrae.country_group, country_two: micronesia.country_group)

      actual_business = Calculation::ResidentDemand.new(micronesia.airports.first, kosrae.airports.last, Date.today).business_demand
      actual_leisure = Calculation::ResidentDemand.new(micronesia.airports.first, kosrae.airports.last, Date.today).leisure_demand
      expected = 0

      assert actual_business == expected
      assert actual_leisure == expected
    end

    it "business demand is equivalent to the island demand curve when between islands, domestic, and the demand-maximizing distance" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_from_base = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2.0 * 2
      expected_from_isolation = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population * 2
      expected = (expected_from_base + expected_from_isolation) / 2.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "business demand is equivalent to the normal demand curve when between islands, domestic, and the demand-maximizing distance and an island exception exists" do
      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      IslandException.create!(market_one: "Pohnpei", market_two: "Kosrae")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2.0 * 2

      assert_in_epsilon actual, expected, 0.000001
    end

    it "leisure demand is equivalent to the island demand curve when between islands, domestic, and the demand-maximizing distance" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      pohnpei = Market.find_by!(name: "Pohnpei")
      yap = Market.find_by!(name: "Yap")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_isolation = Calculation::DemandCurve.new(:leisure).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population * 2
      expected_base = Calculation::DemandCurve.new(:leisure).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population / 2.0 * 2
      expected = (expected_base + expected_isolation) / 2.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "leisure demand is equivalent to the normal demand curve when between islands, domestic, and the demand-maximizing distance and an island exception exists" do
      pohnpei = Market.find_by!(name: "Pohnpei")
      yap = Market.find_by!(name: "Yap")

      IslandException.create!(market_one: "Pohnpei", market_two: "Yap")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected = Calculation::DemandCurve.new(:leisure).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population / 2.0 * 2

      assert_in_epsilon actual, expected, 0.000001
    end

    it "business demand from the island surplus is halved when the destination is not an island" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      Market.find_by!(name: "Kosrae").update!(is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      # between islands gets a surplus of 2x so not being between islands means isolation and base will have the same adjustments
      expected_isolation = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2.0 * 2
      expected_base = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2.0 * 2
      expected = (expected_base + expected_isolation) / 2.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "leisure demand is halved when the destination is not an island" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      Market.find_by!(name: "Yap").update!(is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      yap = Market.find_by!(name: "Yap")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_isolation = Calculation::DemandCurve.new(:leisure).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population / 2.0 * 2
      expected_base = Calculation::DemandCurve.new(:leisure).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population / 2.0 * 2
      expected = (expected_base + expected_isolation) / 2.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is halved when the origin is not an island" do
      Market.find_by!(name: "Pohnpei").update!(is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")
      yap = Market.find_by!(name: "Yap")

      actual_business = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_business = kosrae.populations.first.population / 2.0 * 2

      actual_leisure = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_leisure = yap.populations.first.population / 2.0 * 2

      assert actual_business == expected_business
      assert actual_leisure == expected_leisure
    end

    it "business demand is reduced by a factor of 33 when the origin is an island and the destination is international" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      Market.find_by!(name: "Pohnpei").update!(income: Calculation::ResidentDemand::HIGH_INCOME_BASELINE)
      Market.find_by!(name: "Kosrae").update!(country: "Kosrae Republic", country_group: "Kosrae Republic", income: Calculation::ResidentDemand::HIGH_INCOME_BASELINE)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_isolation = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population * 2.0 / 33.0
      expected_base = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 10.0
      expected = (expected_base + expected_isolation) / 2.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "business demand is reduced by a factor of 4/3rds when the origin is an island and the destination is international but in the same country group" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      Market.find_by!(name: "Kosrae").update!(country: "Kosrae Republic")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_isolation = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 6.0 * 9
      expected_base = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 6.0 * 9 / 2.0
      expected = (expected_base + expected_isolation) / 3.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "leisure demand is reduced by a factor of 12 when the origin is an island and the destination is international" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      Market.find_by!(name: "Yap").update!(country: "Federated States of Micronesia", country_group: "Federated States of Micronesia")

      pohnpei = Market.find_by!(name: "Pohnpei")
      yap = Market.find_by!(name: "Yap")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_isolation = Calculation::DemandCurve.new(:leisure).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population * 2 / 33.0
      expected_base = Calculation::DemandCurve.new(:leisure).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population / 6.0 * 3 * 2.0 / 10.0
      expected = (expected_base + expected_isolation) / 2.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "leisure demand is reduced by a factor of 4/3rds when the origin is an island and the destination is international but in the same country group" do
      allow(Calculation::MarketDollars).to receive(:new).and_return(market_dollars)
      Market.find_by!(name: "Yap").update!(country: "Federated States of Micronesia")

      pohnpei = Market.find_by!(name: "Pohnpei")
      yap = Market.find_by!(name: "Yap")

      actual = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_isolation = Calculation::DemandCurve.new(:leisure).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population / 3.0 * 3
      expected_base = Calculation::DemandCurve.new(:leisure).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, yap.airports.last)) / 100.0 * yap.populations.first.population / 3.0 * 3 / 2.0
      expected = (expected_base + expected_isolation) / 2.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "demand is reduced by an additional factor of 4 when the origin is not an island and the destination is international" do
      Market.find_by!(name: "Pohnpei").update!(country: "Pohnpei Republic", is_island: false, country_group: "Pohnpei Republic")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")
      yap = Market.find_by!(name: "Yap")

      actual_business = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_business = 1000 / 10.0

      actual_leisure = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_leisure = yap.populations.first.population / 10.0

      assert actual_business == expected_business
      assert actual_leisure == expected_leisure
    end

    it "demand is reduced by an additional factor of 4/3rds when the origin is not an island and the destination is international but in the same country group" do
      Market.find_by!(name: "Pohnpei").update!(country: "Pohnpei Republic", is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")
      yap = Market.find_by!(name: "Yap")

      actual_business = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_business = 1000 / 2.0

      actual_leisure = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_leisure = yap.populations.first.population / 2.0

      assert actual_business == expected_business
      assert actual_leisure == expected_leisure
    end

    it "demand is reduced by an additional factor of 3 when the destination does not speak the same language" do
      Market.find_by!(name: "Pohnpei").update!(language: "Pohnpeian", is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")
      yap = Market.find_by!(name: "Yap")

      actual_business = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_business = 1000 / 3.0

      actual_leisure = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_leisure = yap.populations.first.population / 3.0

      assert actual_business == expected_business
      assert actual_leisure == expected_leisure
    end

    it "demand is reduced proportionately to the lower income at the destination" do
      Market.find_by!(name: "Pohnpei").update!(income: 200, is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")
      yap = Market.find_by!(name: "Yap")

      actual_business = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_business = 1000 / 2.0

      actual_leisure = Calculation::ResidentDemand.new(pohnpei.airports.first, yap.airports.last, Date.today).leisure_demand
      expected_leisure = yap.populations.first.population / 2.0

      assert actual_business == expected_business
      assert actual_leisure == expected_leisure
    end

    it "is reduced for longer distances when the origin country is poorer and the flight is international" do
      Market.find_by!(name: "Pohnpei").update!(is_island: false, income: Calculation::ResidentDemand::HIGH_INCOME_BASELINE)
      Market.find_by!(name: "Kosrae").update!(country: "Kosrae Republic", income: 0.5 * Calculation::ResidentDemand::HIGH_INCOME_BASELINE.to_f)
      Airport.find_by!(iata: "KSA").update!(longitude: 143.743821741)  # Halves the demand due to distance

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual_equal = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_threshold_distance = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2 / 2

      assert_in_epsilon actual_equal, expected_threshold_distance, 0.000001

      Market.find_by!(name: "Pohnpei").update!(income: Calculation::ResidentDemand::HIGH_INCOME_BASELINE + 2)  # +2 because income is an int column
      Market.find_by!(name: "Kosrae").update!(income: 0.5 * Calculation::ResidentDemand::HIGH_INCOME_BASELINE.to_f + 1)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual_greater = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_greater = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2 / 2

      assert_in_epsilon actual_greater, expected_greater, 0.000001

      Market.find_by!(name: "Pohnpei").update!(income: Calculation::ResidentDemand::HIGH_INCOME_BASELINE - 2)
      Market.find_by!(name: "Kosrae").update!(income: 0.5 * Calculation::ResidentDemand::HIGH_INCOME_BASELINE.to_f - 1)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual_less = Calculation::ResidentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).business_demand
      expected_less = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2 / 2

      expect(actual_less).to be < expected_less
    end

    it "demand uses the island demand curve when the origin is an island" do
      micronesia = Market.find_by!(name: "Micronesia")
      kosrae = Market.find_by!(name: "Kosrae")

      subject = Calculation::ResidentDemand.new(micronesia.airports.last, kosrae.airports.first, Date.today)

      actual_business = subject.business_demand
      actual_leisure = subject.leisure_demand

      assert actual_business > kosrae.populations.first.population
      assert actual_leisure > kosrae.populations.first.population
    end

    it "demand uses the mainland demand curve when the origin is not an island" do
      Market.find_by!(name: "Micronesia").update!(is_island: false)

      micronesia = Market.find_by!(name: "Micronesia")
      kosrae = Market.find_by!(name: "Kosrae")

      subject = Calculation::ResidentDemand.new(micronesia.airports.last, kosrae.airports.first, Date.today)

      actual_business = subject.business_demand
      actual_leisure = subject.leisure_demand

      assert actual_business < kosrae.populations.first.population
      assert actual_leisure < kosrae.populations.first.population
    end
  end
end
