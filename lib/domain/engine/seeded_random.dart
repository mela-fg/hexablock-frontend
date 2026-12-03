import 'dart:math' as math;

import '../contracts/i_random_seeded.dart';

/// Deterministic PRNG backed by [math.Random] with an explicit seed.
final class SeededRandom implements IRandomSeeded {
  SeededRandom(this.seed) : _random = math.Random(seed);

  @override
  final int seed;

  final math.Random _random;

  @override
  int nextInt(int max) => _random.nextInt(max);

  @override
  double nextDouble() => _random.nextDouble();
}
