require "rails_helper"

RSpec.describe Calculation::MarketDollars do
  date = Date.today
  island_airport = Airport.new(market: Market.new(is_island: true, income: 10000))
  island_airport_territory = Airport.new(market: Market.new(is_island: true, income: 10000, territory_of: "Naoero"))
  mainland_airport = Airport.new(market: Market.new(is_island: false, income: 10000))
  mainland_airport_territory = Airport.new(market: Market.new(is_island: false, income: 10000, territory_of: "Naoero"))

  let(:market_population_calculator) { instance_double(Calculation::MarketPopulation) }
  let(:market_population_calculator_large_island) { instance_double(Calculation::MarketPopulation) }

  before(:each) do
    allow(market_population_calculator).to receive(:government_workers).and_return 10
    allow(market_population_calculator).to receive(:population).and_return 100
    allow(market_population_calculator).to receive(:tourists).and_return 20
    allow(market_population_calculator_large_island).to receive(:government_workers).and_return 10
    allow(market_population_calculator_large_island).to receive(:population).and_return 10000
    allow(market_population_calculator_large_island).to receive(:tourists).and_return 20
  end

  context "business" do
    it "calculates correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(mainland_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(mainland_airport, date)

      assert_in_epsilon subject.business, 1200, 0.0000001
    end

    it "calculates small islands correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(island_airport, date)

      expect(subject.business).to eq 12000
    end

    it "calculates large islands correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport.market, date).and_return(market_population_calculator_large_island)

      subject = described_class.new(island_airport, date)

      assert_in_epsilon subject.business, 360000, 0.00001
    end
  end

  context "government" do
    it "calculates correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(mainland_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(mainland_airport, date)

      expect(subject.government).to eq 6000
    end

    it "calculates territories correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(mainland_airport_territory.market, date).and_return(market_population_calculator)

      subject = described_class.new(mainland_airport_territory, date)

      expect(subject.government).to eq 1500
    end

    it "calculates islands correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(island_airport, date)

      expect(subject.government).to eq 12000
    end

    it "calculates islands correctly for territories" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport_territory.market, date).and_return(market_population_calculator)

      subject = described_class.new(island_airport_territory, date)

      expect(subject.government).to eq 3000
    end
  end

  context "island_component" do
    it "calculates correctly for small islands" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(island_airport, date)

      assert_in_epsilon subject.island_component, 0.09, 0.00001
    end

    it "calculates correctly for large islands" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport.market, date).and_return(market_population_calculator_large_island)

      subject = described_class.new(island_airport, date)

      assert_in_epsilon subject.island_component, 0.02, 0.00001
    end

    it "calculates correctly for mainland" do
      subject = described_class.new(mainland_airport, date)

      expect(subject.island_component).to eq 0
    end
  end

  context "leisure" do
    it "calculates correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(mainland_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(mainland_airport, date)

      expect(subject.leisure).to eq 8800
    end

    it "calculates islands correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(island_airport, date)

      assert_in_delta subject.leisure, 88000, 0.00000001
    end
  end

  context "tourist" do
    it "calculates correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(mainland_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(mainland_airport, date)

      expect(subject.tourist).to eq 7000
    end

    it "calculates islands correctly" do
      expect(Calculation::MarketPopulation).to receive(:new).with(island_airport.market, date).and_return(market_population_calculator)

      subject = described_class.new(island_airport, date)

      expect(subject.tourist).to eq 10500
    end
  end
end
