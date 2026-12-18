#! /usr/bin/env ruby
# frozen_string_literal: true

require "set"
require "numo/narray"
require "numo/pocketfft"
require "benchmark"

input_part_1 = File.read("../#{ARGV[0]}").split("\n")
input_part_2 = [input_part_1.join]

class Barcode

  COLORS = %w[r o y g b v].freeze
  UNKNOWN = "?"

  attr_reader :value

  def initialize(value)
    @value = value.dup.freeze
  end

  def length = value.length

  def known_count   = @known_count   ||= length - unknown_count
  def unknown_count = @unknown_count ||= value.count(UNKNOWN)

  def fully_unknown? = known_count.zero?
  def fully_known?   = unknown_count.zero?

  def colors      = @colors ||= (value.each_char.to_set - [UNKNOWN]).freeze
  def color_count = colors.size

  def color_indicators
    @color_indicators ||= colors.to_h do |color|
      [
        color,
        Numo::DFloat.cast(
          value.each_byte.map { |byte| byte == color.ord ? 1 : 0 }
        )
      ]
    end
  end

  def known_indicator
    @known_indicator ||= Numo::DFloat.cast(
      value.each_byte.map { |byte| byte == UNKNOWN.ord ? 0 : 1 }
    )
  end
end

class Day04

  def initialize(values)
    @barcodes = values.map { |value| Barcode.new(value) }
  end

  def solve
    @barcodes.sum { |barcode| minimum_period(barcode) }
  end

  alias_method :part_1, :solve
  alias_method :part_2, :solve

  private

  def autocorrelation(indicator)
    length = indicator.size

    padded = Numo::DFloat.zeros(2 * length)
    padded[0...length] = indicator

    spectrum = Numo::Pocketfft.fft(padded)
    power_spectrum = spectrum * spectrum.conj

    Numo::Pocketfft.ifft(power_spectrum).real[0...length].round
  end

  def conflict_isolation(barcode)
    known = autocorrelation(barcode.known_indicator)

    matching = barcode.color_indicators.values
      .map { |indicator| autocorrelation(indicator) }
      .reduce(Numo::DFloat.zeros(barcode.length), :+)

    known - matching
  end

  def conflict_distances(barcode)
    conflict_isolation(barcode).gt(0).where
  end

  def invalid_periods(barcode)
    conflicts = conflict_distances(barcode).to_a.to_set

    (1...barcode.length).select do |period|
      (period...barcode.length).step(period).any? do |distance|
        conflicts.include?(distance)
      end
    end.to_set
  end

  def minimum_period(barcode)
    return 1 if barcode.color_count <= 1

    invalid = invalid_periods(barcode)

    (1..barcode.length).find { |period| !invalid.include?(period) }
  end
end

inputs = {
  part_1: input_part_1,
  part_2: input_part_2
}

Benchmark.bm(20) do |benchmark|
  inputs.each do |part, input|
    benchmark.report("Day04::#{part}") do
      printf(
        "%s: Day 04, %s, Value (%d)\n",
        ARGV[0].capitalize,
        part.to_s.capitalize.tr("_", " "),
        Day04.new(input).public_send(part)
      )
    end
  end
end

# Nice!
#                            user     system      total        real
# Day04::part_1          0.079110   0.001040   0.080150 (  0.080398)
# Day04::part_2          0.040638   0.001969   0.042607 (  0.042752)
