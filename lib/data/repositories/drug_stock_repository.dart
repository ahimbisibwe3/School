import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/drug_stock_item.dart';

/// Reads the drug stock and its log (the rules decide who may). Changes go
/// through the Worker (`NotificationApi.saveStockItem` and `adjustStock`),
/// never from here.
class DrugStockRepository {
  final FirebaseFirestore _firestore;

  DrugStockRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// How many of the newest log lines are shown.
  static const int maxLog = 100;

  Stream<List<DrugStockItem>> watchItems() => _firestore
      .collection('drug_stock')
      .orderBy('name')
      .snapshots()
      .map((snap) => [
            for (final d in snap.docs) DrugStockItem.fromMap(d.id, d.data()),
          ]);

  Stream<List<DrugStockLogEntry>> watchLog() => _firestore
      .collection('drug_stock_log')
      .orderBy('at', descending: true)
      .limit(maxLog)
      .snapshots()
      .map((snap) => [
            for (final d in snap.docs)
              DrugStockLogEntry.fromMap(d.id, d.data()),
          ]);
}
