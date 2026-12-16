#! /usr/bin/env ruby

input = File.read("../#{ARGV[0]}").split("\n")

class Day01

  def initialize(values)
    @identifiers   = values.map(&:to_i)
    @count_ordered = @identifiers
      .tally
      .sort_by(&:last)
  end

  def part_1 = compute(highest(3))
  def part_2 = compute(lowest(3))

  private

  def lowest(x)  = @count_ordered.first(x)
  def highest(x) = @count_ordered.last(x)

  def compute(subset) = subset.map(&:first).reduce(:*)
end

puzzel = Day01.new(input.dup)

printf("%s: Day 01, Part 01, Value (%d)\n", ARGV[0].capitalize, puzzel.part_1)

printf("%s: Day 01, Part 02, Value (%d)\n", ARGV[0].capitalize, puzzel.part_2)
