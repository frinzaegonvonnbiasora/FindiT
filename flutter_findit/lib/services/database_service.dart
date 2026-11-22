import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../models/item_model.dart';

class DatabaseService {
  /// Safely check whether Firebase has been initialized
  bool get isFirebaseAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  FirebaseFirestore? get _firestore {
    if (!isFirebaseAvailable) return null;
    try {
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  CollectionReference<Map<String, dynamic>>? get _itemsRef =>
      _firestore?.collection('items');

  // Reactive in-memory store (empty in production; seedItems reserved for tests)
  final List<ItemModel> _inMemoryItems;

  late final StreamController<List<ItemModel>> _itemsStreamController =
      StreamController<List<ItemModel>>.broadcast();

  /// Latest emitted item snapshot for instant initialData across route transitions
  late List<ItemModel> _latestItems = List<ItemModel>.from(_inMemoryItems);
  bool _hasReceivedLiveSnapshot = false;

  DatabaseService({List<ItemModel>? seedItems})
      : _inMemoryItems = List<ItemModel>.from(seedItems ?? const []) {
    // Emit initial dataset
    _itemsStreamController.add(List.unmodifiable(_inMemoryItems));
  }

  /// Synchronous cached items (or empty before first live snapshot when Firebase is active)
  /// so StreamBuilders preserve rendered lists without flashing a spinner on push/pop.
  List<ItemModel>? get currentItemsOrNull {
    if (_itemsRef != null && !_hasReceivedLiveSnapshot) {
      return null;
    }
    return List.unmodifiable(_latestItems);
  }

  List<ItemModel>? getCachedFilteredItems({
    String? typeFilter,
    String? categoryFilter,
    String? buildingFilter,
    String? statusFilter,
    String searchQuery = '',
  }) {
    final current = currentItemsOrNull;
    if (current == null) return null;
    return _filterItems(
      current,
      typeFilter,
      categoryFilter,
      searchQuery,
      buildingFilter: buildingFilter,
      statusFilter: statusFilter,
    );
  }

  List<ItemModel>? getCachedUserReports(String userId) {
    final current = currentItemsOrNull;
    if (current == null) return null;
    return current.where((item) => item.reportedByUserId == userId).toList();
  }

  /// Real-time stream of all campus items unfiltered (used for live counters & dashboards)
  Stream<List<ItemModel>> streamAllItems() {
    final ref = _itemsRef;
    if (ref != null) {
      try {
        return ref.snapshots().map((snapshot) {
          final items = snapshot.docs.map(ItemModel.fromFirestore).toList();
          items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _latestItems = items;
          _hasReceivedLiveSnapshot = true;
          return items;
        });
      } catch (e) {
        debugPrint('Firestore streamAllItems fallback: $e');
      }
    }
    return _itemsStreamController.stream;
  }

  /// Real-time stream of campus items with filter support
  Stream<List<ItemModel>> streamItems({
    String? typeFilter,
    String? categoryFilter,
    String? buildingFilter,
    String? statusFilter,
    String searchQuery = '',
  }) {
    final ref = _itemsRef;
    if (ref != null) {
      try {
        return ref.snapshots().map((snapshot) {
          final items = snapshot.docs.map(ItemModel.fromFirestore).toList();
          items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _latestItems = items;
          _hasReceivedLiveSnapshot = true;
          return _filterItems(
            items,
            typeFilter,
            categoryFilter,
            searchQuery,
            buildingFilter: buildingFilter,
            statusFilter: statusFilter,
          );
        });
      } catch (e) {
        debugPrint('Firestore stream fallback to in-memory: $e');
      }
    }

    // In-memory stream pipeline
    return _itemsStreamController.stream.map((items) {
      return _filterItems(
        items,
        typeFilter,
        categoryFilter,
        searchQuery,
        buildingFilter: buildingFilter,
        statusFilter: statusFilter,
      );
    });
  }

  List<ItemModel> _filterItems(
    List<ItemModel> items,
    String? typeFilter,
    String? categoryFilter,
    String searchQuery, {
    String? buildingFilter,
    String? statusFilter,
  }) {
    final query = searchQuery.trim().toLowerCase();
    return items.where((item) {
      final matchesType = typeFilter == null ||
          typeFilter == 'all' ||
          item.type.value.toLowerCase() == typeFilter.toLowerCase();

      final matchesCategory = categoryFilter == null ||
          categoryFilter == 'All' ||
          categoryFilter == 'All Items' ||
          categoryFilter.startsWith('All Items') ||
          item.category == categoryFilter ||
          (categoryFilter == 'Keys & IDs' &&
              (item.category == ItemCategories.keys ||
                  item.category == ItemCategories.walletsIds)) ||
          (categoryFilter == 'Water Bottles' &&
              (item.category == ItemCategories.others ||
                  item.title.toLowerCase().contains('bottle') ||
                  item.title.toLowerCase().contains('flask')));

      final matchesBuilding = buildingFilter == null ||
          CampusLocations.matchesBuilding(item.location, buildingFilter);

      final matchesStatus = statusFilter == null ||
          statusFilter == 'all' ||
          item.status.value.toLowerCase() == statusFilter.toLowerCase();

      final matchesSearch = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.location.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);

      return matchesType &&
          matchesCategory &&
          matchesBuilding &&
          matchesStatus &&
          matchesSearch;
    }).toList();
  }

  /// Real-time stream of reports created by the current user
  Stream<List<ItemModel>> streamUserReports(String userId) {
    final ref = _itemsRef;
    if (ref != null) {
      try {
        return ref
            .where('reportedByUserId', isEqualTo: userId)
            .snapshots()
            .map((snapshot) {
              final list = snapshot.docs.map(ItemModel.fromFirestore).toList();
              list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              return list;
            });
      } catch (e) {
        debugPrint('Firestore user reports fallback: $e');
      }
    }

    return _itemsStreamController.stream.map((items) {
      return items.where((item) => item.reportedByUserId == userId).toList();
    });
  }

  /// Submit a new Lost or Found item report
  Future<ItemModel> createItemReport({
    required String title,
    required String description,
    required ItemType type,
    required String category,
    required String location,
    required DateTime dateLostOrFound,
    required String imageUrl,
    required String contactInfo,
    String contactPhone = '',
    String messengerHandle = '',
    String discordHandle = '',
    required String reportedByUserId,
    required String reporterName,
  }) async {
    final now = DateTime.now();
    final generatedId = 'itm_${now.millisecondsSinceEpoch}';

    final newItem = ItemModel(
      id: generatedId,
      title: title.trim(),
      description: description.trim(),
      type: type,
      category: category,
      location: location.trim(),
      dateLostOrFound: dateLostOrFound,
      imageUrl: imageUrl.trim(),
      contactInfo: contactInfo.trim(),
      contactPhone: contactPhone.trim(),
      messengerHandle: messengerHandle.trim(),
      discordHandle: discordHandle.trim(),
      reportedByUserId: reportedByUserId,
      reporterName: reporterName.trim(),
      status: ItemStatus.initialStatusFor(type),
      createdAt: now,
      updatedAt: now,
      foundAt: type == ItemType.found ? now : null,
    );

    // Save to Firestore if available
    final ref = _itemsRef;
    if (ref != null) {
      try {
        final docRef = ref.doc(generatedId);
        await docRef
            .set(newItem.toMap(useServerTimestamps: true))
            .timeout(
              const Duration(seconds: 4),
              onTimeout: () {
                debugPrint('[DatabaseService] Firestore set() timed out after 4s. Item stored in memory.');
              },
            );
      } catch (e) {
        debugPrint('[DatabaseService] Firestore save error: $e. Stored in memory.');
      }
    }

    // Always update in-memory & cached list & notify listeners
    _inMemoryItems.insert(0, newItem);
    if (!isFirebaseAvailable || _hasReceivedLiveSnapshot) {
      if (!_latestItems.any((it) => it.id == newItem.id)) {
        _latestItems = [newItem, ..._latestItems];
      }
    }
    _itemsStreamController.add(List.unmodifiable(_inMemoryItems));

    return newItem;
  }

  ItemModel? getItemById(String itemId) => _findCachedItem(itemId);

  ItemModel? _findCachedItem(String itemId) {
    final liveIdx = _latestItems.indexWhere((it) => it.id == itemId);
    if (liveIdx != -1) return _latestItems[liveIdx];
    final memIdx = _inMemoryItems.indexWhere((it) => it.id == itemId);
    if (memIdx != -1) return _inMemoryItems[memIdx];
    return null;
  }

  void _syncCachedItem(ItemModel updated) {
    final memIndex = _inMemoryItems.indexWhere((it) => it.id == updated.id);
    if (memIndex != -1) {
      _inMemoryItems[memIndex] = updated;
    }
    final liveIndex = _latestItems.indexWhere((it) => it.id == updated.id);
    if (liveIndex != -1) {
      final copy = List<ItemModel>.from(_latestItems);
      copy[liveIndex] = updated;
      _latestItems = copy;
    }
    _itemsStreamController.add(List.unmodifiable(_inMemoryItems));
  }

  /// Transition an item status while enforcing FindIt lifecycle rules:
  /// LOST -> FOUND -> CLAIMED -> RETURNED (plus CLAIMED -> FOUND step-back).
  /// Protected transitions (such as reopening RETURNED items) require [forceReopen].
  Future<void> updateItemStatus({
    required String itemId,
    required ItemStatus newStatus,
    bool forceReopen = false,
    String? claimedByUserId,
  }) async {
    final ref = _itemsRef;
    ItemModel? existing = _findCachedItem(itemId);

    if (existing == null && ref != null) {
      try {
        final doc = await ref.doc(itemId).get().timeout(const Duration(seconds: 3));
        if (doc.exists) {
          existing = ItemModel.fromFirestore(doc);
        }
      } catch (e) {
        debugPrint('[DatabaseService] Could not pre-fetch item status: $e');
      }
    }

    if (existing != null) {
      final decision = existing.status.evaluateTransitionTo(
        newStatus,
        reportType: existing.type,
      );
      if (decision.isBlocked) {
        throw StateError(decision.message);
      }
      if (decision.isRequiresConfirmation && !forceReopen) {
        throw StateError(decision.message);
      }
    }

    final now = DateTime.now();
    final isReopeningFromReturned =
        existing != null && existing.status.isFinalized && !newStatus.isFinalized;
    final isSteppingBackToFound =
        existing != null &&
        existing.status == ItemStatus.claimed &&
        newStatus == ItemStatus.found;
    final trimmedClaimer = claimedByUserId?.trim() ?? '';

    if (ref != null) {
      try {
        final updatePayload = <String, dynamic>{
          'status': newStatus.value,
          'updatedAt': FieldValue.serverTimestamp(),
          if (newStatus == ItemStatus.found) 'foundAt': FieldValue.serverTimestamp(),
          if (newStatus == ItemStatus.claimed) 'claimedAt': FieldValue.serverTimestamp(),
          if (newStatus == ItemStatus.claimed && trimmedClaimer.isNotEmpty)
            'claimedByUserId': trimmedClaimer,
          if (newStatus == ItemStatus.returned) 'returnedAt': FieldValue.serverTimestamp(),
          if (isReopeningFromReturned) 'returnedAt': FieldValue.delete(),
          if (isSteppingBackToFound) 'claimedByUserId': FieldValue.delete(),
        };
        await ref
            .doc(itemId)
            .update(updatePayload)
            .timeout(
              const Duration(seconds: 5),
              onTimeout: () {
                debugPrint('[DatabaseService] Firestore updateStatus timed out after 5s.');
              },
            );
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          throw StateError(
            'Permission denied updating this report. Ensure your campus email is verified.',
          );
        }
        debugPrint('[DatabaseService] Firestore updateStatus error: ${e.code} ${e.message}');
      } catch (e) {
        debugPrint('[DatabaseService] Firestore updateStatus error: $e');
      }
    }

    if (existing != null) {
      final updated = existing.copyWith(
        status: newStatus,
        updatedAt: now,
        claimedByUserId: isSteppingBackToFound
            ? ''
            : (newStatus == ItemStatus.claimed && trimmedClaimer.isNotEmpty
                ? trimmedClaimer
                : existing.claimedByUserId),
        foundAt: newStatus == ItemStatus.found ? now : existing.foundAt,
        claimedAt: newStatus == ItemStatus.claimed ? now : existing.claimedAt,
        returnedAt: newStatus == ItemStatus.returned ? now : existing.returnedAt,
        clearReturnedAt: isReopeningFromReturned,
      );
      _syncCachedItem(updated);
    }
  }

  /// Mark a LOST report as FOUND when located.
  Future<void> markItemFound(String itemId) {
    return updateItemStatus(itemId: itemId, newStatus: ItemStatus.found);
  }

  /// Automatically advance a FOUND report to CLAIMED when a claim/recovery
  /// contact is initiated. No-op if already CLAIMED or RETURNED.
  Future<void> initiateItemClaim(
    String itemId, {
    String? claimedByUserId,
  }) async {
    final existing = _findCachedItem(itemId);
    if (existing == null || existing.status != ItemStatus.found) return;
    await updateItemStatus(
      itemId: itemId,
      newStatus: ItemStatus.claimed,
      claimedByUserId: claimedByUserId,
    );
  }

  /// Step back CLAIMED -> FOUND if a pending claim falls through.
  Future<void> releaseClaimToFound(String itemId) {
    return updateItemStatus(itemId: itemId, newStatus: ItemStatus.found);
  }

  /// Mark handover complete (LOST/FOUND/CLAIMED -> RETURNED).
  Future<void> confirmItemReturned(String itemId) {
    return updateItemStatus(itemId: itemId, newStatus: ItemStatus.returned);
  }

  /// Explicitly reopen an archived RETURNED report after user confirmation.
  Future<void> reopenReport(String itemId) {
    final existing = _findCachedItem(itemId);
    final target = (existing != null && existing.claimedAt != null)
        ? ItemStatus.claimed
        : ItemStatus.found;
    return updateItemStatus(
      itemId: itemId,
      newStatus: target,
      forceReopen: true,
    );
  }

  /// Update full report details
  Future<void> updateItemDetails(
    ItemModel updatedItem, {
    bool allowFinalizedEdit = false,
  }) async {
    final existing = _findCachedItem(updatedItem.id);
    if (existing != null && existing.status.isFinalized && !allowFinalizedEdit) {
      throw StateError(
        'Archived RETURNED reports are protected from accidental edits. Reopen or confirm editing first.',
      );
    }

    final ref = _itemsRef;
    if (ref != null) {
      try {
        await ref
            .doc(updatedItem.id)
            .update({
              'title': updatedItem.title.trim(),
              'description': updatedItem.description.trim(),
              'type': updatedItem.type.value,
              'category': updatedItem.category,
              'location': updatedItem.location.trim(),
              'dateLostOrFound': Timestamp.fromDate(updatedItem.dateLostOrFound),
              'imageUrl': updatedItem.imageUrl.trim(),
              'contactInfo': updatedItem.contactInfo.trim(),
              'contactPhone': updatedItem.contactPhone.trim(),
              'messengerHandle': updatedItem.messengerHandle.trim(),
              'discordHandle': updatedItem.discordHandle.trim(),
              'status': updatedItem.status.value,
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(
              const Duration(seconds: 4),
              onTimeout: () {
                debugPrint('[DatabaseService] Firestore updateItemDetails timed out after 4s.');
              },
            );
      } catch (e) {
        debugPrint('[DatabaseService] Firestore updateItemDetails error: $e');
      }
    }

    _syncCachedItem(updatedItem);
  }

  /// Updates an existing item's persisted imageUrl (e.g. after background Storage upload)
  Future<void> updateItemImageUrl({
    required String itemId,
    required String imageUrl,
  }) async {
    final trimmedUrl = imageUrl.trim();
    if (trimmedUrl.isEmpty) return;

    final ref = _itemsRef;
    if (ref != null) {
      try {
        await ref
            .doc(itemId)
            .update({
              'imageUrl': trimmedUrl,
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(
              const Duration(seconds: 4),
              onTimeout: () {
                debugPrint('[DatabaseService] updateItemImageUrl timed out after 4s.');
              },
            );
      } catch (e) {
        debugPrint('[DatabaseService] updateItemImageUrl error: $e');
      }
    }

    final existing = _findCachedItem(itemId);
    if (existing != null) {
      _syncCachedItem(existing.copyWith(
        imageUrl: trimmedUrl,
        updatedAt: DateTime.now(),
      ));
    }
  }

  /// Delete a report permanently
  Future<void> deleteItemReport(String itemId) async {
    final ref = _itemsRef;
    if (ref != null) {
      try {
        await ref.doc(itemId).delete();
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          throw StateError(
            'Permission denied deleting this report. Only the verified owner can delete it.',
          );
        }
        debugPrint('Firestore delete error: ${e.code} ${e.message}');
      } catch (e) {
        debugPrint('Firestore delete error: $e');
      }
    }

    _inMemoryItems.removeWhere((it) => it.id == itemId);
    _latestItems = _latestItems.where((it) => it.id != itemId).toList();
    _itemsStreamController.add(List.unmodifiable(_inMemoryItems));
  }
}
