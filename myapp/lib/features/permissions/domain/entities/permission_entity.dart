/// İzin türleri
enum PermissionType {
  location,
  notification,
}

/// İzin durumu
enum PermissionStatus {
  granted, // İzin verilmiş
  denied, // İzin reddedilmiş
  permanentlyDenied, // Kalıcı olarak reddedilmiş
  restricted, // Kısıtlanmış (iOS)
  limited, // Sınırlı (iOS)
}

/// İzin entity
class PermissionEntity {
  final PermissionType type;
  final PermissionStatus status;
  final String title;
  final String description;
  final bool isRequired; // Uygulamanın çalışması için gerekli mi?

  const PermissionEntity({
    required this.type,
    required this.status,
    required this.title,
    required this.description,
    this.isRequired = true,
  });

  /// İzin verilmiş mi?
  bool get isGranted => status == PermissionStatus.granted;

  /// İzin verilmemiş mi?
  bool get isDenied => !isGranted;

  /// İzin istenebilir mi? (permanentlyDenied değilse)
  bool get canRequest => status != PermissionStatus.permanentlyDenied;
}

