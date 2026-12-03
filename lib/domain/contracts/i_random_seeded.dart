/// Injectable seeded RNG contract enabling deterministic replay and testing.
abstract interface class IRandomSeeded {
  int get seed;
  int nextInt(int max);
  double nextDouble();
}
