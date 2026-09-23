import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminMetricsSnapshot {
  final int products;
  final int pendingAudits;
  final int recheckAudits;
  final int pendingOrders;
  final int devices;
  final int reviews;
  final int reports;
  final int notificationsToday;
  final int notificationsWeek;

  const AdminMetricsSnapshot({
    required this.products,
    required this.pendingAudits,
    required this.recheckAudits,
    required this.pendingOrders,
    required this.devices,
    required this.reviews,
    required this.reports,
    required this.notificationsToday,
    required this.notificationsWeek,
  });

  static const empty = AdminMetricsSnapshot(
    products: 0,
    pendingAudits: 0,
    recheckAudits: 0,
    pendingOrders: 0,
    devices: 0,
    reviews: 0,
    reports: 0,
    notificationsToday: 0,
    notificationsWeek: 0,
  );
}

class AdminMetricsService {
  final FirebaseFirestore _db;
  AdminMetricsService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  Stream<AdminMetricsSnapshot> watch(
      {Duration refresh = const Duration(minutes: 5)}) async* {
    yield await load();
    await for (final _ in Stream.periodic(refresh)) {
      yield await load();
    }
  }

  Future<AdminMetricsSnapshot> load() async {
    try {
      int products = 0;
      int devices = 0;
      int reviews = 0;
      int reports = 0;

      try {
        final r = await _db.collection('productos').count().get();
        products = r.count ?? 0;
      } catch (_) {
        final snap = await _db.collection('productos').limit(10000).get();
        products = snap.docs.length;
      }

      try {
        final r = await _db.collection('dispositivos').count().get();
        devices = r.count ?? 0;
      } catch (_) {
        final snap = await _db.collection('dispositivos').limit(10000).get();
        devices = snap.docs.length;
      }

      try {
        final r =
            await _db.collection('comentarios_clientes').count().get();
        reviews = r.count ?? 0;
      } catch (_) {
        final snap =
            await _db.collection('comentarios_clientes').limit(10000).get();
        reviews = snap.docs.length;
      }

      try {
        final r = await _db.collection('reportes_codigos').count().get();
        reports = r.count ?? 0;
      } catch (_) {
        final snap =
            await _db.collection('reportes_codigos').limit(10000).get();
        reports = snap.docs.length;
      }

      final auditsSnap = await _db
          .collection('auditoria_reportes')
          .orderBy('hora_fin', descending: true)
          .limit(500)
          .get();

      var pendingAudits = 0;
      var recheckAudits = 0;
      for (final doc in auditsSnap.docs) {
        final status = (doc.data()['estado'] ?? '').toString();
        if (status == 'pendiente_revision' ||
            status == 'rechequeo_finalizado') {
          pendingAudits++;
        }
        if (status == 'rechequeo' || status == 'con_fallas') {
          recheckAudits++;
        }
      }

      final ordersSnap = await _db
          .collection('pedidos')
          .orderBy('fecha', descending: true)
          .limit(200)
          .get();

      var pendingOrders = 0;
      for (final doc in ordersSnap.docs) {
        final status = (doc.data()['estado'] ?? '').toString();
        if (status == 'en_espera' ||
            status == 'pendiente' ||
            status == 'nuevo' ||
            status == 'recibido') {
          pendingOrders++;
        }
      }

      int notificationsToday = 0;
      int notificationsWeek = 0;
      try {
        final ahora = DateTime.now();
        final inicioDia = DateTime(ahora.year, ahora.month, ahora.day);
        final inicioSemana = inicioDia.subtract(Duration(days: ahora.weekday - 1));
        
        final notifSnap = await _db
            .collection('historial_avisos')
            .orderBy('fecha', descending: true)
            .limit(500)
            .get();

        for (final doc in notifSnap.docs) {
          final fecha = doc.data()['fecha'] as Timestamp?;
          if (fecha != null) {
            final fechaNotif = fecha.toDate();
            if (fechaNotif.isAfter(inicioDia)) {
              notificationsToday++;
            }
            if (fechaNotif.isAfter(inicioSemana)) {
              notificationsWeek++;
            }
          }
        }
      } catch (_) {}

      return AdminMetricsSnapshot(
        products: products,
        pendingAudits: pendingAudits,
        recheckAudits: recheckAudits,
        pendingOrders: pendingOrders,
        devices: devices,
        reviews: reviews,
        reports: reports,
        notificationsToday: notificationsToday,
        notificationsWeek: notificationsWeek,
      );
    } catch (_) {
      return AdminMetricsSnapshot.empty;
    }
  }
}
