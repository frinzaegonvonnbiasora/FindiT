import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String studentOrStaffId;
  final String department;
  final String contactPhone;
  final String messengerHandle;
  final String discordHandle;
  final String photoUrl;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.studentOrStaffId,
    required this.department,
    this.contactPhone = '',
    this.messengerHandle = '',
    this.discordHandle = '',
    this.photoUrl = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'studentOrStaffId': studentOrStaffId.trim(),
      'department': department.trim(),
      'contactPhone': contactPhone.trim(),
      'messengerHandle': messengerHandle.trim(),
      'discordHandle': discordHandle.trim(),
      'photoUrl': photoUrl.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw StateError('User document ${doc.id} does not exist.');
    }
    return UserModel.fromMap(data, doc.id);
  }

  factory UserModel.fromMap(Map<String, dynamic> data, [String? documentId]) {
    final rawCreatedAt = data['createdAt'];
    DateTime parsedCreatedAt = DateTime.now();
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    }

    return UserModel(
      uid: (data['uid'] as String?) ?? documentId ?? '',
      fullName: (data['fullName'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      studentOrStaffId: (data['studentOrStaffId'] as String?) ?? '',
      department: (data['department'] as String?) ?? '',
      contactPhone: (data['contactPhone'] as String?) ?? '',
      messengerHandle: (data['messengerHandle'] as String?) ?? '',
      discordHandle: (data['discordHandle'] as String?) ?? '',
      photoUrl: (data['photoUrl'] as String?) ?? '',
      createdAt: parsedCreatedAt,
    );
  }

  UserModel copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? studentOrStaffId,
    String? department,
    String? contactPhone,
    String? messengerHandle,
    String? discordHandle,
    String? photoUrl,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      studentOrStaffId: studentOrStaffId ?? this.studentOrStaffId,
      department: department ?? this.department,
      contactPhone: contactPhone ?? this.contactPhone,
      messengerHandle: messengerHandle ?? this.messengerHandle,
      discordHandle: discordHandle ?? this.discordHandle,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
