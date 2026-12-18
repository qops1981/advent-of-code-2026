#! /usr/bin/env ruby
# frozen_string_literal: true

require "set"
require "matrix"
require "benchmark"

input = File.read("../#{ARGV[0]}").split("\n")

class Light
  attr_reader :id, :connections

  def initialize(id)
    @id = id
    @connections = Set.new
  end

  def connect(light)
    connections.add(light)
  end

  def degree = connections.size
end

class Airfield
  attr_reader :lights

  def initialize(instructions)
    @lights = Hash.new { |hash, id| hash[id] = Light.new(id) }

    instructions.each do |instruction|
      id, connections = instruction.split("-")
      light = @lights[id.to_i]

      connections.split(",").each do |connection|
        neighbor = @lights[connection.to_i]

        light.connect(neighbor)
        neighbor.connect(light)
      end
    end
  end

  # For a complete square grid G = Pₙ □ Pₙ:
  #   |V| = n²
  #   n = √|V|
  def side_length = Integer.sqrt(lights.size)

  # Identify the corner vertices of a square grid:
  #   C = {v ∈ V | deg(v) = 2}
  #
  # For a complete square grid with n ≥ 2:
  #   |C| = 4
  def corners = lights.values.select { |light| light.degree == 2 }

  # Compute shortest-path distances from an origin vertex using BFS.
  #
  # Initial conditions:
  #   D₀ = {origin}
  #   d(origin) = 0
  #
  # Recurrence relations:
  #   Dₖ₊₁ = (⋃ N(v), for v ∈ Dₖ) ∖ dom(d)
  #   d(v) = k + 1, for v ∈ Dₖ₊₁
  #
  # N(v) represents the adjacency set of vertex v.
  # dom(d) represents all vertices with an assigned distance.
  #
  # Time complexity:  O(V + E)
  # Space complexity: O(V)
  def distances_from(origin)
    distances = { origin => 0 }
    frontier = Set[origin]

    until frontier.empty?
      frontier = frontier.each_with_object(Set.new) do |light, successors|
        light.connections.each do |neighbor|
          next if distances.key?(neighbor)

          distances[neighbor] = distances[light] + 1
          successors.add(neighbor)
        end
      end
    end

    distances
  end

  # Construct shortest-path distance maps from two adjacent corners.
  #
  # For a square grid with side length n:
  #   d(A, B) = n - 1
  #
  # Either adjacent corner is valid due to rotational
  # and reflectional symmetry.
  def anchor_distances
    candidates = corners
    origin = candidates.first
    distances_a = distances_from(origin)

    adjacent = candidates.find do |corner|
      distances_a[corner] == side_length - 1
    end

    [distances_a, distances_from(adjacent)]
  end

  # Recover Cartesian coordinates from Manhattan distances
  # to two adjacent corner anchors.
  #
  # L = n - 1
  # A = (0, 0)
  # B = (L, 0)
  #
  # Simultaneous linear equations:
  #   dₐ = x + y
  #   dᵦ = L - x + y
  #
  # Closed-form solutions:
  #   x = (dₐ - dᵦ + L) / 2
  #   y = (dₐ + dᵦ - L) / 2
  def coordinates
    distances_a, distances_b = anchor_distances
    length = side_length - 1

    distances_a.to_h do |light, distance_a|
      distance_b = distances_b.fetch(light)

      x = (distance_a - distance_b + length) / 2
      y = (distance_a + distance_b - length) / 2

      [light, [x, y]]
    end
  end

  # Invert the bijective coordinate mapping:
  #
  #   C = {0, ..., n - 1}²
  #   φ: V → C
  #   φ⁻¹: C → V
  #
  # Each vertex occupies exactly one coordinate, and each
  # grid coordinate corresponds to exactly one vertex.
  def coordinate_map = coordinates.invert

  # Extract the Cartesian coordinate vectors of the anchor vertices.
  #
  # Given the coordinate mapping:
  #   φ: V → ℤ²
  #
  # Construct the ordered collection:
  #   A = (φ(v₁), φ(v₂), ..., φ(vₖ))
  #
  # The ordering corresponds to the supplied vertex IDs.
  #
  # Time complexity:  O(V + E + k)
  # Space complexity: O(V + k)
  #
  # Where k is the number of anchor vertices.
  def anchor_coordinates(*ids)
    positions = coordinates

    ids.map do |id|
      Vector.elements(positions.fetch(lights.fetch(id)))
    end
  end

  # Apply an affine transformation to a Cartesian coordinate.
  #
  #   T(p) = Mp + t
  #
  # Where:
  #   p ∈ ℤ²       — original coordinate vector
  #   M ∈ D₄       — rotation or reflection matrix
  #   t ∈ ℤ²       — translation vector
  #   T(p) ∈ ℤ²    — transformed coordinate vector
  #
  # Time complexity:  O(1)
  # Space complexity: O(1)
  def transform_coordinate(coordinate, matrix, translation)
    matrix * coordinate + translation
  end

  # Resolve an affine transformation algebraically using
  # three non-collinear anchor vertices.
  #
  # Eliminate translation by constructing displacement bases:
  #
  #   P = [p₂ - p₁, p₃ - p₁]
  #   Q = [q₂ - q₁, q₃ - q₁]
  #
  # Given:
  #   Q = MP
  #
  # Solve for the transformation matrix:
  #   M = QP⁻¹
  #
  # Recover the translation vector:
  #   t = q₁ - Mp₁
  #
  # Preconditions:
  #   det(P) ≠ 0
  #   The anchors describe a valid rigid grid transformation.
  #
  # Time complexity:  O(1)
  # Space complexity: O(1)
  def resolve_transformation(source, destination)
    p1, p2, p3 = source
    q1, q2, q3 = destination

    p = Matrix.columns([p2 - p1, p3 - p1])
    q = Matrix.columns([q2 - q1, q3 - q1])

    matrix = q * p.inverse
    translation = q1 - matrix * p1

    [matrix, translation]
  end
end

class Day06

  DESTINATION_ANCHORS = [
    Vector[47, 30],
    Vector[29, 59],
    Vector[56, 35]
  ].freeze

  def initialize(instructions)
    @airfield = Airfield.new(instructions)
  end

  # For an odd-sided square grid, the unique center is:
  #   c = ⌊n / 2⌋
  #   P = (c, c)
  #
  # Apply the inverse coordinate mapping to retrieve the center vertex.
  def part_1
    center = @airfield.side_length / 2
    @airfield.coordinate_map.fetch([center, center]).id
  end

  # Resolve the transformation through matrix inversion
  # and apply it to the target vertex.
  def part_2
    *source, target = @airfield.anchor_coordinates(1, 2, 3, 2026)

    matrix, translation = @airfield.resolve_transformation(
      source, DESTINATION_ANCHORS
    )

    @airfield.transform_coordinate(target, matrix, translation).to_a.map(&:to_i)
  end
end

Benchmark.bm(25) do |benchmark|
  %i[part_1 part_2].each do |part|
    benchmark.report("Day06::#{part}") do
      result = Day06.new(input).public_send(part)

      printf(
        "%s: Day 06, %s, Value (%s)\n",
        ARGV[0].capitalize,
        part.to_s.capitalize.tr("_", " "),
        Array(result).join(",")
      )
    end
  end
end

# Nice!
#                                 user     system      total        real
# Day06::part_1               0.003795   0.000991   0.004786 (  0.004804)
# Day06::part_2               0.004655   0.000000   0.004655 (  0.004673)
