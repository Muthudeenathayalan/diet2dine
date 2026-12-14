import 'dart:async';

/// Safely parses a Firestore `Timestamp`, `DateTime`, ISO-8601 `String`,
/// or epoch milliseconds `int` into a `DateTime?` without crashing on `.toDate`.
DateTime? parseFlexibleDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  try {
    final dynamic res = (value as dynamic).toDate();
    if (res is DateTime) return res;
  } catch (_) {}
  return null;
}

/// Combines patient-scoped Firestore queries (`where('userId', isEqualTo: pid)`)
/// so non-Super-Admin Dietitians never execute collection-wide `.snapshots()`
/// queries that Firestore Security Rules reject with `permission-denied`.
Stream<List<T>> combinePatientStreams<T>({
  required Iterable<String> patientIds,
  required Stream<List<T>> Function(String patientId) streamForPatient,
  int Function(T a, T b)? sortBy,
}) {
  final ids = patientIds.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
  if (ids.isEmpty) {
    return Stream.value(<T>[]);
  }

  late final StreamController<List<T>> controller;
  final latestByPatient = <String, List<T>>{};
  final subs = <StreamSubscription<List<T>>>[];

  void emitMerged() {
    if (controller.isClosed) return;
    final combined = <T>[];
    for (final pid in ids) {
      final list = latestByPatient[pid];
      if (list != null) combined.addAll(list);
    }
    if (sortBy != null && combined.length > 1) {
      combined.sort(sortBy);
    }
    controller.add(combined);
  }

  controller = StreamController<List<T>>(
    onListen: () {
      for (final pid in ids) {
        final sub = streamForPatient(pid).listen(
          (items) {
            latestByPatient[pid] = items;
            emitMerged();
          },
          onError: (_) {
            latestByPatient.putIfAbsent(pid, () => <T>[]);
            emitMerged();
          },
        );
        subs.add(sub);
      }
    },
    onCancel: () async {
      for (final sub in subs) {
        await sub.cancel();
      }
      subs.clear();
    },
  );

  return controller.stream;
}
