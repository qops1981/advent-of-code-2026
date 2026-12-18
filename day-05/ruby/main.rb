#! /usr/bin/env ruby
# frozen_string_literal: true

require "set"
require "benchmark"

input = File.read("../#{ARGV[0]}").scan(/\[([^\]]+)\]/).flatten

class Button
  attr_reader :instruction

  def initialize(instruction)
    @instruction = instruction.dup.freeze
    @operation = interpret(@instruction)
  end

  def call(value) = @operation.call(value)

  private

  def interpret(instruction)
    case instruction
    when /\A\d+\z/
      ->(value) { (value.to_s + instruction).to_i }

    when /\A\*(\d+)\z/
      number = $1.to_i
      ->(value) { value * number }

    when /\A\/(\d+)\z/
      number = $1.to_i
      ->(value) { value / number }

    when /\A(\d+)->(\d+)\z/
      source, target = $1, $2
      ->(value) { value.to_s.gsub(source, target).to_i }

    when "oct"
      ->(value) { value.to_s(8).to_i }

    when "bksp"
      ->(value) { value / 10 }

    else
      raise ArgumentError, "Unknown instruction: #{instruction}"
    end
  end
end

class Microwave
  MAX_VALUE = 9_999

  attr_reader :buttons

  def initialize(instructions)
    @buttons = instructions.map { |instruction| Button.new(instruction) }.freeze
  end

  # Represents an implicit directed graph where each integer is a vertex
  # and each button operation defines a directed edge to another vertex.
  #
  # U = {0, 1, ..., 9999}
  # F = {f₁, f₂, ..., fₙ}
  #
  # Constrained transition function:
  #   gᵢ(x) = fᵢ(x) if fᵢ(x) ≤ MAX_VALUE
  #   gᵢ(x) = x     otherwise
  #
  # T(x) = {gᵢ(x) | fᵢ ∈ F}
  #
  # Rejected transitions produce self-loops in the directed graph.
  def successors(value)
    buttons.map do |button|
      result = button.call(value)
      result <= MAX_VALUE ? result : value
    end.to_set
  end
end

class Day05

  def initialize(instructions)
    @microwave = Microwave.new(instructions)
  end

  def part_1 = reachable_values(3).sum
  def part_2 = reachable_values.sum

  private

  # Set-theoretic frontier expansion:
  #
  # Dₖ = states first discovered at depth k
  # Sₖ = all states discovered through depth k
  # T(x) = successor set of state x
  #
  # Dₖ₊₁ = (⋃ T(x), for x ∈ Dₖ) ∖ Sₖ
  #
  # The union eliminates duplicate successors, while the set difference
  # prevents revisiting previously discovered states and traversing cycles.
  def expand_frontier(frontier, visited)
    frontier.flat_map do |value|
      @microwave.successors(value).to_a
    end.to_set - visited
  end

  # Breadth-first exploration over a finite directed graph.
  #
  # Initial conditions:
  #   D₀ = S₀ = {0}
  #
  # Recurrence relations:
  #   Dₖ₊₁ = (⋃ T(x), for x ∈ Dₖ) ∖ Sₖ
  #   Sₖ₊₁ = Sₖ ∪ Dₖ₊₁
  #
  # Termination conditions:
  #   Bounded:   k = max_presses or Dₖ = ∅
  #   Unbounded: Dₖ = ∅ (fixed-point convergence)
  #
  # Time complexity:  O(B × V)
  # Space complexity: O(V)
  #
  # B = number of available buttons
  # V = number of distinct reachable states (V ≤ 10,000)
  def reachable_values(max_presses = nil)
    visited  = Set[0]
    frontier = Set[0]

    loop.with_index do |_, depth|
      break if max_presses && depth >= max_presses

      frontier = expand_frontier(frontier, visited)
      break if frontier.empty?

      visited.merge(frontier)
    end

    visited
  end
end

Benchmark.bm(20) do |benchmark|
  %i[part_1 part_2].each do |part|
    benchmark.report("Day05::#{part}") do
      printf(
        "%s: Day 05, %s, Value (%d)\n",
        ARGV[0].capitalize,
        part.to_s.capitalize.tr("_", " "),
        Day05.new(input).public_send(part)
      )
    end
  end
end

# Nice!
#                            user     system      total        real
# Day05::part_1          0.000098   0.000019   0.000117 (  0.000115)
# Day05::part_2          0.025621   0.001019   0.026640 (  0.026788)
