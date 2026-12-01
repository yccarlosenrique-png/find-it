import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _ts(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

class ChatMessage {
  ChatMessage({required this.fromEmail, required this.fromName, required this.text, required this.sentAt});

  final String fromEmail;
  final String fromName;
  final String text;
  final DateTime sentAt;

  Map<String, dynamic> toMap() =>
      {'fromEmail': fromEmail, 'fromName': fromName, 'text': text, 'sentAt': Timestamp.fromDate(sentAt)};

  factory ChatMessage.fromMap(Map<String, dynamic> d) => ChatMessage(
        fromEmail: d['fromEmail'] as String? ?? '',
        fromName: d['fromName'] as String? ?? '',
        text: d['text'] as String? ?? '',
        sentAt: _ts(d['sentAt']),
      );
}

enum NotificationKind { message, match, alert, closed, category }

class AppNotification {
  AppNotification({
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.itemId,
    this.read = false,
    this.id,
    this.toEmail,
  });

  final String? id;
  final String? toEmail;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? itemId;
  bool read;

  Map<String, dynamic> toMap(String to) => {
        'toEmail': to,
        'kind': kind.name,
        'title': title,
        'body': body,
        'createdAt': Timestamp.fromDate(createdAt),
        'itemId': itemId,
        'read': read,
      };

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return AppNotification(
      id: doc.id,
      toEmail: d['toEmail'] as String?,
      kind: NotificationKind.values.byName(d['kind'] as String? ?? 'category'),
      title: d['title'] as String? ?? '',
      body: d['body'] as String? ?? '',
      createdAt: _ts(d['createdAt']),
      itemId: d['itemId'] as String?,
      read: d['read'] as bool? ?? false,
    );
  }
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.role = 'Estudiante · IV semestre',
    this.phone = '',
  });

  final String id;
  String name;
  final String email;
  final String role;
  String phone;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  String get firstName => name.trim().split(' ').first;
}
