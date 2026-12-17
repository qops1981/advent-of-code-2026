#! /usr/bin/env ruby

require "etc"
require "set"
require "matrix"
require "benchmark"

input = File.read("../#{ARGV[0]}").split("\n").map(&:chars)


# Fun with Set Theory, Combinatorial Geometry, Linear Algebra, and Parallel Processing
module Day03
  class Puzzel

    def initialize(values)
      @map = values
    end

    def solve
      raise NotImplementedError
    end

    private

    def indexed_map
      @indexed_map ||= @map.each_with_index.to_h do |row, y|
        [
          y,
          row
            .each_index
            .select { |x| row[x] == "#" }
            .to_set
        ]
      end
    end
  end

  class Part1 < Puzzel

    def solve
      square_counts.sum
    end

    private

    def row_pairs
      indexed_map.keys.combination(2).lazy
    end

    def row_intersections
      row_pairs.map do |y1, y2|
        [
          y2 - y1,
          indexed_map[y1] & indexed_map[y2]
        ]
      end
    end

    def square_counts
      row_intersections.map do |side_length, columns|
        columns.count { |x| columns.include?(x + side_length) }
      end
    end
  end

  class Part2Sequential < Puzzel

    ROTATION_MATRICES = [
      Matrix[[ 0, -1], [ 1,  0]].freeze, #  90 Degrees
      Matrix[[ 0,  1], [-1,  0]].freeze  # -90 Degrees
    ].freeze

    def solve
      rotated_square_counts.sum / 4
    end

    private

    def tree_coordinates
      @tree_coordinates ||= indexed_map.flat_map do |y, columns|
        columns.map { |x| Vector[x, y] }
      end.to_set
    end

    def coordinate_pairs
      tree_coordinates.to_a.combination(2).lazy
    end

    def side_vectors
      coordinate_pairs.map do |a, b|
        [a, b, b - a]
      end
    end

    def rotated_vectors
      side_vectors.map do |a, b, vector|
        [
          a,
          b,
          ROTATION_MATRICES.map { |matrix| matrix * vector }
        ]
      end
    end

    def rotated_square_counts
      rotated_vectors.map do |a, b, rotations|
        rotations.count do |rotation|
          tree_coordinates.include?(a + rotation) &&
            tree_coordinates.include?(b + rotation)
        end
      end
    end
  end

  class Part2Parallel < Part2Sequential

    def solve(worker_count: Etc.nprocessors)
      parallel_square_counts(worker_count).sum / 4
    end

    private

    def coordinate_pairs
      coordinates = tree_coordinates.to_a

      Enumerator.new do |pairs|
        (@worker_id...coordinates.size).step(@worker_count) do |i|
          ((i + 1)...coordinates.size).each do |j|
            pairs << [coordinates[i], coordinates[j]]
          end
        end
      end.lazy
    end

    def parallel_square_counts(worker_count)
      tree_coordinates

      workers = Array.new(worker_count) do |worker_id|
        reader, writer = IO.pipe

        pid = Process.fork do
          reader.close

          @worker_id = worker_id
          @worker_count = worker_count

          Marshal.dump(rotated_square_counts.sum, writer)

          writer.close
          exit! 0
        end

        writer.close

        [pid, reader]
      end

      workers.map do |pid, reader|
        begin
          Marshal.load(reader)
        ensure
          reader.close
          Process.wait(pid)
        end
      end
    end
  end
end

printf("%s: Day 03, Part 01, Value (%d)\n", ARGV[0].capitalize, Day03::Part1.new(input).solve)

printf("%s: Day 03, Part 02, Value (%d)\n", ARGV[0].capitalize, Day03::Part2Sequential.new(input).solve)

printf("%s: Day 03 Parallel, Part 02, Value (%d)\n", ARGV[0].capitalize, Day03::Part2Parallel.new(input).solve)

Benchmark.bm(20) do |benchmark|
  [
    Day03::Part1,
    Day03::Part2Sequential,
    Day03::Part2Parallel
  ].each do |part|
    benchmark.report(part.name) do
      puts "#{part.name}: #{part.new(input).solve}"
    end
  end
end
