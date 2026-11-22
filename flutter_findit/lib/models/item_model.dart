import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' show IconData, Icons;

class CampusLocationInfo {
  final String name;
  final String subtitle;
  final IconData icon;

  const CampusLocationInfo({
    required this.name,
    required this.subtitle,
    required this.icon,
  });
}

class CampusLocations {
  static const String allZones = 'All Campus Zones';
  static const String leisureCoast = 'Leisure Coast Resort';
  static const String isudd = 'IsUdD';
  static const String mainCampus = 'Main Campus';
  static const String fameBuilding = 'Fame Building';
  static const String eBuilding = 'E Building';

  static const List<String> all = [
    leisureCoast,
    isudd,
    mainCampus,
    fameBuilding,
    eBuilding,
  ];

  static const List<CampusLocationInfo> hubs = [
    CampusLocationInfo(
      name: allZones,
      subtitle: 'All Desks & Recovery Hubs',
      icon: Icons.domain_rounded,
    ),
    CampusLocationInfo(
      name: leisureCoast,
      subtitle: 'Front Desk & Guest Services',
      icon: Icons.beach_access_rounded,
    ),
    CampusLocationInfo(
      name: isudd,
      subtitle: 'Security & Student Concierge',
      icon: Icons.school_rounded,
    ),
    CampusLocationInfo(
      name: mainCampus,
      subtitle: 'Central Admin & Security Desk',
      icon: Icons.account_balance_rounded,
    ),
    CampusLocationInfo(
      name: fameBuilding,
      subtitle: 'Admin Office & Lobby Station',
      icon: Icons.business_rounded,
    ),
    CampusLocationInfo(
      name: eBuilding,
      subtitle: 'Faculty Wing & Student Lounge',
      icon: Icons.apartment_rounded,
    ),
  ];

  static bool matchesBuilding(String location, String buildingFilter) {
    if (buildingFilter == allZones || buildingFilter.isEmpty) return true;
    final loc = location.toLowerCase();
    final filter = buildingFilter.toLowerCase();
    if (loc.contains(filter)) return true;

    if (filter.contains('isudd') && loc.contains('isudd')) return true;
    if (filter.contains('leisure coast') && loc.contains('leisure coast')) return true;
    if (filter.contains('main campus') && loc.contains('main campus')) return true;
    if (filter.contains('fame') && loc.contains('fame')) return true;
    if (filter.contains('e building') &&
        (loc.contains('e building') || loc.contains('building e') || loc.contains('e-bldg'))) {
      return true;
    }
    return false;
  }
}

enum ItemType {
  lost,
  found;

  String get value => name;

  static ItemType fromString(String value) {
    return ItemType.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => ItemType.lost,
    );
  }
}

enum StatusTransitionKind {
  allowed,
  requiresConfirmation,
  blocked,
}

class StatusTransitionDecision {
  final StatusTransitionKind kind;
  final String message;

  const StatusTransitionDecision({
    required this.kind,
    required this.message,
  });

  bool get isAllowed => kind == StatusTransitionKind.allowed;
  bool get isRequiresConfirmation =>
      kind == StatusTransitionKind.requiresConfirmation;
  bool get isBlocked => kind == StatusTransitionKind.blocked;
}

enum ItemStatus {
  lost,
  found,
  claimed,
  returned;

  String get value => name;

  int get stageIndex {
    switch (this) {
      case ItemStatus.lost:
        return 0;
      case ItemStatus.found:
        return 1;
      case ItemStatus.claimed:
        return 2;
      case ItemStatus.returned:
        return 3;
    }
  }

  bool get isFinalized => this == ItemStatus.returned;

  bool isCompletedBefore(ItemStatus current) => stageIndex < current.stageIndex;

  static ItemStatus initialStatusFor(ItemType type) =>
      type == ItemType.lost ? ItemStatus.lost : ItemStatus.found;

  String get displayLabel {
    switch (this) {
      case ItemStatus.lost:
        return 'LOST';
      case ItemStatus.found:
        return 'FOUND';
      case ItemStatus.claimed:
        return 'CLAIMED';
      case ItemStatus.returned:
        return 'RETURNED';
    }
  }

  StatusTransitionDecision evaluateTransitionTo(
    ItemStatus target, {
    required ItemType reportType,
  }) {
    if (target == this) {
      return StatusTransitionDecision(
        kind: StatusTransitionKind.blocked,
        message: 'Report is already $displayLabel.',
      );
    }

    switch (this) {
      case ItemStatus.lost:
        return StatusTransitionDecision(
          kind: StatusTransitionKind.allowed,
          message: 'Advance report from LOST to ${target.displayLabel}.',
        );

      case ItemStatus.found:
        if (target == ItemStatus.lost) {
          if (reportType == ItemType.found) {
            return const StatusTransitionDecision(
              kind: StatusTransitionKind.blocked,
              message:
                  'Found item reports start at FOUND and cannot revert to LOST.',
            );
          }
          return const StatusTransitionDecision(
            kind: StatusTransitionKind.requiresConfirmation,
            message:
                'Revert this lost-item report from FOUND back to LOST?',
          );
        }
        return StatusTransitionDecision(
          kind: StatusTransitionKind.allowed,
          message: 'Advance report from FOUND to ${target.displayLabel}.',
        );

      case ItemStatus.claimed:
        if (target == ItemStatus.returned) {
          return const StatusTransitionDecision(
            kind: StatusTransitionKind.allowed,
            message: 'Mark handover complete and archive as RETURNED.',
          );
        }
        if (target == ItemStatus.found) {
          return const StatusTransitionDecision(
            kind: StatusTransitionKind.allowed,
            message: 'Step back from CLAIMED to FOUND if a claim fell through.',
          );
        }
        return const StatusTransitionDecision(
          kind: StatusTransitionKind.blocked,
          message:
              'Step back to FOUND first before reverting an active claim to LOST.',
        );

      case ItemStatus.returned:
        if (target == ItemStatus.lost && reportType == ItemType.found) {
          return const StatusTransitionDecision(
            kind: StatusTransitionKind.blocked,
            message:
                'Found item reports start at FOUND and cannot revert to LOST.',
          );
        }
        return StatusTransitionDecision(
          kind: StatusTransitionKind.requiresConfirmation,
          message:
              'This report is completed (RETURNED). Reopen it as ${target.displayLabel}?',
        );
    }
  }

  static ItemStatus fromString(String value) {
    return ItemStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => ItemStatus.lost,
    );
  }
}

class ItemCategories {
  static const String electronics = 'Electronics';
  static const String walletsIds = 'Wallets/IDs';
  static const String booksNotes = 'Books/Notes';
  static const String clothing = 'Clothing';
  static const String keys = 'Keys';
  static const String others = 'Others';

  static const List<String> all = [
    electronics,
    walletsIds,
    booksNotes,
    clothing,
    keys,
    others,
  ];
}

class ItemModel {
  final String id;
  final String title;
  final String description;
  final ItemType type;
  final String category;
  final String location;
  final DateTime dateLostOrFound;
  final String imageUrl;
  final String contactInfo;
  final String contactPhone;
  final String messengerHandle;
  final String discordHandle;
  final String reportedByUserId;
  final String reporterName;
  final String claimedByUserId;
  final ItemStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? foundAt;
  final DateTime? claimedAt;
  final DateTime? returnedAt;

  const ItemModel({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.category,
    required this.location,
    required this.dateLostOrFound,
    required this.imageUrl,
    required this.contactInfo,
    this.contactPhone = '',
    this.messengerHandle = '',
    this.discordHandle = '',
    required this.reportedByUserId,
    required this.reporterName,
    this.claimedByUserId = '',
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.foundAt,
    this.claimedAt,
    this.returnedAt,
  });

  Map<String, dynamic> toMap({bool useServerTimestamps = false}) {
    return {
      'id': id,
      'title': title.trim(),
      'description': description.trim(),
      'type': type.value,
      'category': category,
      'location': location.trim(),
      'dateLostOrFound': Timestamp.fromDate(dateLostOrFound),
      'imageUrl': imageUrl.trim(),
      'contactInfo': contactInfo.trim(),
      'contactPhone': contactPhone.trim(),
      'messengerHandle': messengerHandle.trim(),
      'discordHandle': discordHandle.trim(),
      'reportedByUserId': reportedByUserId,
      'ownerId': reportedByUserId,
      'reporterName': reporterName.trim(),
      if (claimedByUserId.trim().isNotEmpty)
        'claimedByUserId': claimedByUserId.trim(),
      'status': status.value,
      'createdAt': useServerTimestamps
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt),
      'updatedAt': useServerTimestamps
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(updatedAt),
      if (foundAt != null) 'foundAt': Timestamp.fromDate(foundAt!),
      if (claimedAt != null) 'claimedAt': Timestamp.fromDate(claimedAt!),
      if (returnedAt != null) 'returnedAt': Timestamp.fromDate(returnedAt!),
    };
  }

  factory ItemModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('Item document ${doc.id} does not exist.');
    }
    return ItemModel.fromMap(data, doc.id);
  }

  factory ItemModel.fromMap(Map<String, dynamic> data, [String? documentId]) {
    DateTime parseDate(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
      return DateTime.now();
    }

    DateTime? parseOptionalDate(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is String) return DateTime.tryParse(raw);
      return null;
    }

    return ItemModel(
      id: (data['id'] as String?) ?? documentId ?? '',
      title: (data['title'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      type: ItemType.fromString((data['type'] as String?) ?? 'lost'),
      category: (data['category'] as String?) ?? ItemCategories.others,
      location: (data['location'] as String?) ?? '',
      dateLostOrFound: parseDate(data['dateLostOrFound']),
      imageUrl: (data['imageUrl'] as String?) ?? '',
      contactInfo: (data['contactInfo'] as String?) ?? '',
      contactPhone: (data['contactPhone'] as String?) ?? '',
      messengerHandle: (data['messengerHandle'] as String?) ?? '',
      discordHandle: (data['discordHandle'] as String?) ?? '',
      reportedByUserId: (data['reportedByUserId'] as String?) ?? (data['ownerId'] as String?) ?? '',
      reporterName: (data['reporterName'] as String?) ?? '',
      claimedByUserId: (data['claimedByUserId'] as String?) ?? '',
      status: ItemStatus.fromString((data['status'] as String?) ?? 'lost'),
      createdAt: parseDate(data['createdAt']),
      updatedAt: parseDate(data['updatedAt']),
      foundAt: parseOptionalDate(data['foundAt']),
      claimedAt: parseOptionalDate(data['claimedAt']),
      returnedAt: parseOptionalDate(data['returnedAt']),
    );
  }

  ItemModel copyWith({
    String? id,
    String? title,
    String? description,
    ItemType? type,
    String? category,
    String? location,
    DateTime? dateLostOrFound,
    String? imageUrl,
    String? contactInfo,
    String? contactPhone,
    String? messengerHandle,
    String? discordHandle,
    String? reportedByUserId,
    String? reporterName,
    String? claimedByUserId,
    ItemStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? foundAt,
    DateTime? claimedAt,
    DateTime? returnedAt,
    bool clearFoundAt = false,
    bool clearClaimedAt = false,
    bool clearReturnedAt = false,
  }) {
    return ItemModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      category: category ?? this.category,
      location: location ?? this.location,
      dateLostOrFound: dateLostOrFound ?? this.dateLostOrFound,
      imageUrl: imageUrl ?? this.imageUrl,
      contactInfo: contactInfo ?? this.contactInfo,
      contactPhone: contactPhone ?? this.contactPhone,
      messengerHandle: messengerHandle ?? this.messengerHandle,
      discordHandle: discordHandle ?? this.discordHandle,
      reportedByUserId: reportedByUserId ?? this.reportedByUserId,
      reporterName: reporterName ?? this.reporterName,
      claimedByUserId: claimedByUserId ?? this.claimedByUserId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      foundAt: clearFoundAt ? null : (foundAt ?? this.foundAt),
      claimedAt: clearClaimedAt ? null : (claimedAt ?? this.claimedAt),
      returnedAt: clearReturnedAt ? null : (returnedAt ?? this.returnedAt),
    );
  }
}
