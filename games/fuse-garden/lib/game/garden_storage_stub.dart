abstract interface class GardenStorage {
  Future<String?> read();

  Future<void> write(String value);

  Future<void> clear();
}

GardenStorage createGardenStorage() => _UnavailableGardenStorage();

final class _UnavailableGardenStorage implements GardenStorage {
  @override
  Future<void> clear() async {}

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String value) async {}
}
