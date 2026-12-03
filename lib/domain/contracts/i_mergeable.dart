/// Scoped bounded-generic contract for mergeable cell contents (e.g. Hexa Merge).
abstract interface class IMergeable<T> {
  bool canMergeWith(T other);
  T mergeWith(T other);
}
