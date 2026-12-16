#! /usr/bin/env ruby

input = File.read("../#{ARGV[0]}").split("\n").first.chars

class Day01

  WAYPOINT_PATTERN = "roygbv".chars.freeze

  def initialize(values)
    @waypoints = values
  end

  def part_1
    sequential_distances.reduce(:+)
  end

  def part_2
    greedy_distances.reduce(:+)
  end

  private

  def position(x) = WAYPOINT_PATTERN.index(x)

  def sequential_distances
    ( ["r"] + @waypoints )
      .each_cons(2)
      .map { |from, to| distance_table[from][to] }
  end

  def greedy_distances(spos: "r", lds: [])
    until @waypoints.empty?
      spos, distance = farthest_available(spos)
      lds << distance

      @waypoints.delete_at(@waypoints.index(spos))
    end

    lds
  end

  def farthest_available(point)
    distance_table[point].find { |waypoint, _| @waypoints.include?(waypoint) }
  end

  def distance_table
    @distance_table ||= WAYPOINT_PATTERN.to_h {|wk| [ wk, ranked_distances(wk) ]}
  end

  def ranked_distances(wk)
    WAYPOINT_PATTERN.to_h do |wv|
      [
        wv, directed_circular_distance(position(wk), position(wv))
      ]
    end.sort_by(&:last).reverse.to_h
  end

  def directed_circular_distance(from, to, size: 6)
    return size if from == to
    (to - from) % size
  end
end

puzzel = Day01.new(input.dup)

printf("%s: Day 01, Part 01, Value (%d)\n", ARGV[0].capitalize, puzzel.part_1)

printf("%s: Day 01, Part 02, Value (%d)\n", ARGV[0].capitalize, puzzel.part_2)
