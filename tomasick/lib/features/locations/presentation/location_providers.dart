import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/drift_location_repository.dart';
import '../domain/location_tag.dart';

/// Watches all saved plant/bed locations ordered alphabetically (`FR-29`).
final locationsListProvider = StreamProvider.autoDispose<List<LocationTag>>((
  Ref ref,
) {
  return ref.watch(locationRepositoryProvider).watchLocations();
});

/// Lookup map from location ID to [LocationTag] for quick badge rendering.
final locationMapProvider = Provider.autoDispose<Map<int, LocationTag>>((
  Ref ref,
) {
  final List<LocationTag> items =
      ref.watch(locationsListProvider).asData?.value ?? const <LocationTag>[];
  return <int, LocationTag>{
    for (final LocationTag item in items) item.id: item,
  };
});
