require "rails_helper"

RSpec.describe Demandable do
  airport1 = Airport.new(market: Market.new(country: "United States", language: "English", income: 1))
  airport2 = Airport.new(market: Market.new(country: "United States", language: "American", income: 2))
  airport3 = Airport.new(market: Market.new(country: "Canada", country_group: "Empire of Canada", language: "English"))
  airport4 = Airport.new(market: Market.new(country: "Not Canada", country_group: "Empire of Canada"))

  context "domestic?" do
    it "is true when the airports are in the same country" do
      subject = TestClass.new(airport1, airport2, Date.today)

      expect(subject.send(:domestic?)).to be true
    end

    it "is false when the airports are in different countries" do
      subject = TestClass.new(airport1, airport3, Date.today)

      expect(subject.send(:domestic?)).to be false
    end
  end

  context "initialization" do
    it "initializes successfully with no opts" do
      subject = TestClass.new(airport1, airport2, Date.today)

      expect(subject.instance_variable_get(:@flight_distance)).to be nil
      expect(Calculation::Distance).to receive(:between_airports).with(airport1, airport2).and_return 100

      expect(subject.send(:flight_distance)).to eq 100
      expect(subject.instance_variable_get(:@flight_distance)).to eq 100
    end

    it "sets any opts as instance variables" do
      subject = TestClass.new(airport1, airport2, Date.today, foo: 10, bar: 100, flight_distance: 200)

      expect(subject.instance_variable_get(:@foo)).to eq 10
      expect(subject.instance_variable_get(:@bar)).to eq 100
      expect(subject.instance_variable_get(:@flight_distance)).to eq 200

      expect(Calculation::Distance).not_to receive(:new)

      expect(subject.send(:flight_distance)).to eq 200
      expect(subject.instance_variable_get(:@flight_distance)).to eq 200
    end
  end

  context "relative_income" do
    it "is the ratio of the destination income to the origin when the destination income is lower" do
      subject = TestClass.new(airport2, airport1, Date.today)

      expect(subject.send(:relative_income)).to eq 0.5
    end

    it "is the ratio of the destination income to the origin when the destination income is higher" do
      subject = TestClass.new(airport1, airport2, Date.today)

      expect(subject.send(:relative_income)).to eq 2
    end
  end

  context "same_country_group?" do
    it "is true when the airports are in the same country group" do
      subject = TestClass.new(airport3, airport4, Date.today)

      expect(subject.send(:domestic?)).to be false
      expect(subject.send(:same_country_group?)).to be true
    end

    it "is false when the airports are in different country groups" do
      subject = TestClass.new(airport1, airport3, Date.today)

      expect(subject.send(:domestic?)).to be false
      expect(subject.send(:same_country_group?)).to be false
    end
  end

  context "same_language?" do
    it "is true when the airports' markets speak the same language" do
      subject = TestClass.new(airport1, airport3, Date.today)

      expect(subject.send(:same_language?)).to be true
    end

    it "is false when the airports' markets do not speak the same language" do
      subject = TestClass.new(airport1, airport2, Date.today)

      expect(subject.send(:same_language?)).to be false
    end
  end
end

class TestClass
  include Demandable
end
