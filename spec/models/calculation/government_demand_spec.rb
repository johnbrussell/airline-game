require "rails_helper"

RSpec.describe Calculation::GovernmentDemand do
  before(:each) do
    population_1 = Population.new(
      year: 2020,
      population: 2000,
    )
    tourists_1 = Tourists.new(
      year: 1999,
      volume: 1999,
    )
    airport_1 = Airport.new(
      latitude: 6.9851,
      longitude: 158.209,
      iata: "PNI",
      elevation: 10,
      runway: 6000,
      exclusive_catchment: 5,
      start_gates: 1,
      easy_gates: 1,
    )
    Market.new(
      name: "Pohnpei",
      is_island: true,
      is_national_capital: true,
      country: "Micronesia",
      country_group: "United States",
      income: 100,
      airports: [airport_1],
      populations: [population_1],
      tourists: [tourists_1],
      language: "English",
    ).save!
    population_2 = Population.new(
      year: 2020,
      population: 1000,
    )
    tourists_2 = Tourists.new(
      year: 1999,
      volume: 1999,
    )
    airport_2 = Airport.new(
      latitude: 5.35698,
      longitude: 162.957993,
      iata: "KSA",
      elevation: 10,
      runway: 6000,
      start_gates: 1,
      easy_gates: 1,
    )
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
    population_3 = Population.new(
      year: 2020,
      population: 3000,
    )
    tourists_3 = Tourists.new(
      year: 1999,
      volume: 1999,
    )
    airport_3a = Airport.new(
      latitude: 5.35698,
      longitude: 162.957993,
      iata: "KSA2",
      elevation: 10,
      runway: 6000,
      start_gates: 1,
      easy_gates: 1,
      exclusive_catchment: 1,
    )
    airport_3b = Airport.new(
      latitude: 6,
      longitude: 164,
      iata: "southwest of KWA",
      elevation: 10,
      runway: 6000,
      start_gates: 1,
      easy_gates: 1,
      exclusive_catchment: 1
    )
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
    inertia_route_service = instance_double(Calculation::InertiaRouteService, flight_cost: 10000)
    allow(Calculation::InertiaRouteService).to receive(:new).and_return(inertia_route_service)
  end

  context "demand" do
    it "is zero when origin and destination market are the same" do
      micronesia = Market.find_by!(name: "Micronesia")

      actual = Calculation::GovernmentDemand.new(micronesia.airports.first, micronesia.airports.last, Date.today).demand
      expected = 0

      assert actual == expected
    end

    it "is zero when the origin is not a national capital" do
      micronesia = Market.find_by!(name: "Micronesia")
      pohnpei = Market.find_by!(name: "Pohnpei")

      actual = Calculation::GovernmentDemand.new(micronesia.airports.first, pohnpei.airports.last, Date.today).demand
      expected = 0

      assert actual == expected
    end

    it "is zero when the origin and destination markets are rivals" do
      micronesia = Market.find_by!(name: "Micronesia")
      kosrae = Market.find_by!(name: "Kosrae")
      kosrae.update!(country_group: "Federated States of Micronesia", is_national_capital: true)
      RivalCountryGroup.create!(country_one: kosrae.country_group, country_two: micronesia.country_group)

      actual = Calculation::GovernmentDemand.new(kosrae.airports.first, micronesia.airports.last, Date.today).demand
      expected = 0

      assert actual == expected
    end

    it "is equivalent to the isolated demand curve when between islands, domestic, and the demand-maximizing distance" do
      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is equivalent to the normal demand curve when between islands, domestic, and the demand-maximizing distance when an island exception exists" do
      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      IslandException.create!(market_one: "Pohnpei", market_two: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2.0 * 2

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is halved when the destination is not an island" do
      Market.find_by!(name: "Kosrae").update!(is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 2.0 * 2

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is halved when the origin is not an island" do
      Market.find_by!(name: "Pohnpei").update!(is_island: false)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = kosrae.populations.first.population / 2.0 * 2

      assert actual == expected
    end

    it "is reduced by a factor of 100 when the destination is international" do
      Market.find_by!(name: "Kosrae").update!(country: "Kosrae Republic", country_group: "Kosrae Republic")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 100.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is reduced by a factor of 33 when the destination is international but in the same country group" do
      Market.find_by!(name: "Kosrae").update!(country: "Kosrae Republic")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 33.0 * kosrae.populations.first.population / 100.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is reduced by an additional factor of 100 when the origin is not an island and the destination is international" do
      Market.find_by!(name: "Pohnpei").update!(country: "Pohnpei Republic", is_island: false, country_group: "Pohnpei Republic")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = 1000 / 100.0

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is increased when the destination is a national capital" do
      Market.find_by!(name: "Kosrae").update!(is_national_capital: true, country: "Kosrae Republic", country_group: "Micronesia")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = 1000 / 100.0 * 20

      assert_in_epsilon actual, expected, 0.000001
    end

    it "does not change when the language is different at the destination" do
      Market.find_by!(name: "Kosrae").update!(language: "Kosraean")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population

      assert_in_epsilon actual, expected, 0.000001
    end

    it "does not change when the income is lower at the destination and the flight is domestic" do
      Market.find_by!(name: "Pohnpei").update!(income: 200)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_flat_demand_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is reduced proportional to the cube of the lower income at the destination when the flight is international" do
      Market.find_by!(name: "Pohnpei").update!(income: 200)
      Market.find_by!(name: "Kosrae").update!(country: "Kosrae Republic")

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected = Calculation::DemandCurve.new(:business).relative_demand_declining_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 33 / 4 / 2

      assert_in_epsilon actual, expected, 0.000001
    end

    it "is reduced for longer distances when the origin country is poorer and the flight is international" do
      Market.find_by!(name: "Pohnpei").update!(income: Calculation::GovernmentDemand::HIGH_INCOME_BASELINE)
      Market.find_by!(name: "Kosrae").update!(country: "Kosrae Republic", income: 0.5 * Calculation::GovernmentDemand::HIGH_INCOME_BASELINE.to_f)
      Airport.find_by!(iata: "KSA").update!(longitude: 143.743821741)  # Halves the demand due to distance

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual_equal = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected_threshold_distance = Calculation::DemandCurve.new(:business).relative_demand_declining_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 33 / 4 / 2

      assert_in_epsilon actual_equal, expected_threshold_distance, 0.000001

      Market.find_by!(name: "Pohnpei").update!(income: Calculation::GovernmentDemand::HIGH_INCOME_BASELINE + 2)  # +2 because income is an int column
      Market.find_by!(name: "Kosrae").update!(income: 0.5 * Calculation::GovernmentDemand::HIGH_INCOME_BASELINE.to_f + 1)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual_greater = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected_greater = Calculation::DemandCurve.new(:business).relative_demand_declining_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 33 / 4 / 2

      assert_in_epsilon actual_greater, expected_greater, 0.000001

      Market.find_by!(name: "Pohnpei").update!(income: Calculation::GovernmentDemand::HIGH_INCOME_BASELINE - 2)
      Market.find_by!(name: "Kosrae").update!(income: 0.5 * Calculation::GovernmentDemand::HIGH_INCOME_BASELINE.to_f - 1)

      pohnpei = Market.find_by!(name: "Pohnpei")
      kosrae = Market.find_by!(name: "Kosrae")

      actual_less = Calculation::GovernmentDemand.new(pohnpei.airports.first, kosrae.airports.first, Date.today).demand
      expected_less = Calculation::DemandCurve.new(:business).relative_demand_declining_isolated(Calculation::Distance.between_airports(pohnpei.airports.first, kosrae.airports.first)) / 100.0 * kosrae.populations.first.population / 33 / 4 / 2

      expect(actual_less).to be < expected_less
    end

    it "uses the isolated demand curve when the origin is an island" do
      Market.find_by!(name: "Micronesia").update!(is_national_capital: true)

      micronesia = Market.find_by!(name: "Micronesia")
      kosrae = Market.find_by!(name: "Kosrae")

      subject = Calculation::GovernmentDemand.new(micronesia.airports.last, kosrae.airports.first, Date.today)

      actual = subject.demand

      expect(actual).to eq kosrae.populations.first.population
    end

    it "uses the normal demand curve when the origin is an island and the destination has an IslandException" do
      Market.find_by!(name: "Micronesia").update!(is_national_capital: true)

      micronesia = Market.find_by!(name: "Micronesia")
      kosrae = Market.find_by!(name: "Kosrae")

      IslandException.create!(market_one: "Micronesia", market_two: "Kosrae")

      subject = Calculation::GovernmentDemand.new(micronesia.airports.last, kosrae.airports.first, Date.today)

      actual = subject.demand

      assert actual < kosrae.populations.first.population
    end

    it "uses the mainland demand curve when the origin is not an island" do
      Market.find_by!(name: "Micronesia").update!(is_island: false)

      micronesia = Market.find_by!(name: "Micronesia")
      kosrae = Market.find_by!(name: "Kosrae")

      subject = Calculation::GovernmentDemand.new(micronesia.airports.last, kosrae.airports.first, Date.today)

      actual = subject.demand

      assert actual < kosrae.populations.first.population
    end
  end
end
