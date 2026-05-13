class AppSettings {
  final bool notificationsEnabled;
  final bool highStressNotificationsEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final double audioVolume;
  final String dataSource;
  final String bluetoothDeviceName;
  final String bluetoothDeviceId;

  const AppSettings({
    required this.notificationsEnabled,
    required this.highStressNotificationsEnabled,
    required this.dailyReminderHour,
    required this.dailyReminderMinute,
    required this.audioVolume,
    required this.dataSource,
    required this.bluetoothDeviceName,
    required this.bluetoothDeviceId,
  });

  const AppSettings.initial()
    : notificationsEnabled = true,
      highStressNotificationsEnabled = true,
      dailyReminderHour = 20,
      dailyReminderMinute = 0,
      audioVolume = 0.75,
      dataSource = 'manual',
      bluetoothDeviceName = '',
      bluetoothDeviceId = '';

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      highStressNotificationsEnabled:
          json['highStressNotificationsEnabled'] as bool? ?? true,
      dailyReminderHour: (json['dailyReminderHour'] as num?)?.round() ?? 20,
      dailyReminderMinute: (json['dailyReminderMinute'] as num?)?.round() ?? 0,
      audioVolume: (json['audioVolume'] as num?)?.toDouble() ?? 0.75,
      dataSource: json['dataSource'] as String? ?? 'manual',
      bluetoothDeviceName: json['bluetoothDeviceName'] as String? ?? '',
      bluetoothDeviceId: json['bluetoothDeviceId'] as String? ?? '',
    );
  }

  AppSettings copyWith({
    bool? notificationsEnabled,
    bool? highStressNotificationsEnabled,
    int? dailyReminderHour,
    int? dailyReminderMinute,
    double? audioVolume,
    String? dataSource,
    String? bluetoothDeviceName,
    String? bluetoothDeviceId,
  }) {
    return AppSettings(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      highStressNotificationsEnabled:
          highStressNotificationsEnabled ?? this.highStressNotificationsEnabled,
      dailyReminderHour: dailyReminderHour ?? this.dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute ?? this.dailyReminderMinute,
      audioVolume: audioVolume ?? this.audioVolume,
      dataSource: dataSource ?? this.dataSource,
      bluetoothDeviceName: bluetoothDeviceName ?? this.bluetoothDeviceName,
      bluetoothDeviceId: bluetoothDeviceId ?? this.bluetoothDeviceId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationsEnabled': notificationsEnabled,
      'highStressNotificationsEnabled': highStressNotificationsEnabled,
      'dailyReminderHour': dailyReminderHour,
      'dailyReminderMinute': dailyReminderMinute,
      'audioVolume': audioVolume,
      'dataSource': dataSource,
      'bluetoothDeviceName': bluetoothDeviceName,
      'bluetoothDeviceId': bluetoothDeviceId,
    };
  }
}
