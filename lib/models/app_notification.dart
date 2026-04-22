enum AppNotificationType {
  menu,
  deadline,
  order,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isUnread = true,
  });

  final String id;
  final AppNotificationType type;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isUnread;

  AppNotification copyWith({bool? isUnread}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      timestamp: timestamp,
      isUnread: isUnread ?? this.isUnread,
    );
  }
}
