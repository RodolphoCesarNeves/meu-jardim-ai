import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'plant_store.dart';

final plantStoreProvider = ChangeNotifierProvider<PlantStore>((ref) {
  final store = PlantStore();
  store.load();
  return store;
});
