import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/app_settings.dart';
import '../models/local_user_profile.dart';
import '../models/stress_prediction.dart';
import '../models/user_event.dart';
import '../models/user_profile.dart';
import '../services/app_preferences_store.dart';
import '../services/recommendation_engine.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'manual_input_screen.dart';
import 'practices_screen.dart';
import 'stats_screen.dart';

class SettingsScreen extends StatefulWidget {
  final ManualInputData manualInputData;
  final StressPrediction stressPrediction;
  final UserProfile userProfile;
  final List<UserEvent> history;
  final Future<void> Function()? onClearHistory;

  const SettingsScreen({
    super.key,
    required this.manualInputData,
    required this.stressPrediction,
    required this.userProfile,
    required this.history,
    this.onClearHistory,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  late final AnimationController _b1x;
  late final AnimationController _b1y;
  late final AnimationController _b2x;
  late final AnimationController _b2y;
  late final AnimationController _b3x;
  late final AnimationController _b3y;

  final int _selectedNavItem = 3;
  final AppPreferencesStore _preferencesStore = const AppPreferencesStore();
  AppSettings _settings = const AppSettings.initial();
  LocalUserProfile _localProfile = const LocalUserProfile.empty();

  final List<_NavItem> _navItems = const [
    _NavItem(asset: 'assets/icons/Home.svg'),
    _NavItem(asset: 'assets/icons/Grid.svg'),
    _NavItem(asset: 'assets/icons/Activity2.svg'),
    _NavItem(asset: 'assets/icons/Settings.svg'),
  ];

  @override
  void initState() {
    super.initState();

    _b1x = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _b1y = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
    _b2x = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 32),
    )..repeat();
    _b2y = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
    _b3x = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 38),
    )..repeat();
    _b3y = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 42),
    )..repeat();

    _loadPreferences();
  }

  @override
  void dispose() {
    _b1x.dispose();
    _b1y.dispose();
    _b2x.dispose();
    _b2y.dispose();
    _b3x.dispose();
    _b3y.dispose();
    super.dispose();
  }

  int get _manualMeasurementsCount {
    return widget.history
        .where((event) => event.type == UserEventType.manualMetricsSaved)
        .length;
  }

  int get _practiceOpenCount {
    return widget.userProfile.practiceOpens.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
  }

  TimeOfDay get _dailyReminderTime {
    return TimeOfDay(
      hour: _settings.dailyReminderHour,
      minute: _settings.dailyReminderMinute,
    );
  }

  Future<void> _loadPreferences() async {
    final settings = await _preferencesStore.loadSettings();
    final profile = await _preferencesStore.loadProfile();

    if (!mounted) {
      return;
    }

    setState(() {
      _settings = settings;
      _localProfile = profile;
    });
  }

  Future<void> _saveSettings(AppSettings settings) async {
    setState(() {
      _settings = settings;
    });
    await _preferencesStore.saveSettings(settings);
  }

  Future<void> _saveProfile(LocalUserProfile profile) async {
    setState(() {
      _localProfile = profile;
    });
    await _preferencesStore.saveProfile(profile);
  }

  void _handleNavTap(int index) {
    if (index == _selectedNavItem) {
      return;
    }

    switch (index) {
      case 0:
        _goHome();
        break;
      case 1:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PracticesScreen(
              manualInputData: widget.manualInputData,
              stressPrediction: widget.stressPrediction,
              userProfile: widget.userProfile,
              history: widget.history,
              recommendations: const RecommendationEngine().recommend(
                prediction: widget.stressPrediction,
                profile: widget.userProfile,
                localProfile: _localProfile,
              ),
              stressLevel: widget.stressPrediction.level,
              selectedGoal: _localProfile.primaryGoal,
              onClearHistory: widget.onClearHistory,
            ),
          ),
        );
        break;
      case 2:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => StatsScreen(
              manualInputData: widget.manualInputData,
              stressPrediction: widget.stressPrediction,
              userProfile: widget.userProfile,
              history: widget.history,
              onClearHistory: widget.onClearHistory,
            ),
          ),
        );
        break;
    }
  }

  void _goHome() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  Future<void> _pickReminderTime() async {
    final result = await showTimePicker(
      context: context,
      initialTime: _dailyReminderTime,
    );

    if (result == null) {
      return;
    }

    setState(() {
      _settings = _settings.copyWith(
        dailyReminderHour: result.hour,
        dailyReminderMinute: result.minute,
      );
    });
    await _preferencesStore.saveSettings(_settings);
  }

  Future<void> _clearHistory() async {
    final clearHistory = widget.onClearHistory;

    if (clearHistory == null) {
      _showMessage('Очистка истории недоступна на этом экране');
      return;
    }

    await clearHistory();

    if (!mounted) {
      return;
    }

    _goHome();
  }

  Future<void> _deleteLocalProfile() async {
    await _preferencesStore.deleteCurrentAccount();

    if (!mounted) {
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (_) => false,
    );
  }

  Future<void> _signOut() async {
    await _preferencesStore.signOut();

    if (!mounted) {
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (_) => false,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  String get _dataSourceLabel {
    return _settings.dataSource == 'bluetooth'
        ? 'Bluetooth устройство'
        : 'Ручной ввод';
  }

  String get _bluetoothDeviceLabel {
    return _settings.bluetoothDeviceName.trim().isEmpty
        ? 'Не подключено'
        : _settings.bluetoothDeviceName.trim();
  }

  Future<bool> _ensureBluetoothPermissions() async {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();

    final permanentlyDenied = statuses.values.any(
      (status) => status.isPermanentlyDenied,
    );

    if (permanentlyDenied) {
      _showMessage('Разрешите Bluetooth в настройках устройства');
      await openAppSettings();
      return false;
    }

    final granted = statuses.values.every(
      (status) => status.isGranted || status.isLimited,
    );

    if (!granted) {
      _showMessage('Bluetooth-разрешения не выданы');
    }

    return granted;
  }

  Future<void> _openBluetoothScanner() async {
    final allowed = await _ensureBluetoothPermissions();
    if (!allowed) {
      return;
    }

    final adapterState = await FlutterBluePlus.adapterState.first;
    if (adapterState != BluetoothAdapterState.on) {
      _showMessage('Включите Bluetooth на устройстве');
      return;
    }

    try {
      await FlutterBluePlus.stopScan();
      unawaited(
        FlutterBluePlus.startScan(timeout: const Duration(seconds: 10)),
      );
    } catch (_) {
      _showMessage('Не удалось начать сканирование Bluetooth');
      return;
    }

    if (!mounted) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF24202A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: _buildBluetoothScannerSheet,
    );

    await FlutterBluePlus.stopScan();
  }

  Widget _buildBluetoothScannerSheet(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Bluetooth устройства',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    FlutterBluePlus.stopScan();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Закрыть'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Выберите браслет или часы из списка найденных BLE-устройств.',
              style: TextStyle(
                color: Colors.white.withOpacity(0.68),
                fontSize: 14,
                fontFamily: 'Stem',
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 340,
              child: StreamBuilder<List<ScanResult>>(
                stream: FlutterBluePlus.scanResults,
                builder: (context, snapshot) {
                  final results = (snapshot.data ?? [])
                      .where((result) => _deviceName(result).isNotEmpty)
                      .toList();

                  if (results.isEmpty) {
                    return Center(
                      child: Text(
                        'Идёт поиск устройств...',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.72),
                          fontSize: 16,
                          fontFamily: 'Stem',
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, __) =>
                        Divider(color: Colors.white.withOpacity(0.10)),
                    itemBuilder: (context, index) {
                      final result = results[index];
                      final name = _deviceName(result);
                      final id = result.device.remoteId.str;

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFC58BFF),
                          child: Icon(
                            Icons.bluetooth_rounded,
                            color: Color(0xFF181818),
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          id,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.58),
                            fontFamily: 'Stem',
                          ),
                        ),
                        trailing: Text(
                          '${result.rssi} dBm',
                          style: const TextStyle(
                            color: Color(0xFFC58BFF),
                            fontFamily: 'Stem',
                          ),
                        ),
                        onTap: () => _connectBluetoothDevice(result),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _deviceName(ScanResult result) {
    final platformName = result.device.platformName.trim();
    if (platformName.isNotEmpty) {
      return platformName;
    }

    return result.advertisementData.advName.trim();
  }

  Future<void> _connectBluetoothDevice(ScanResult result) async {
    final device = result.device;
    final name = _deviceName(result).isEmpty
        ? 'BLE устройство'
        : _deviceName(result);
    final id = device.remoteId.str;

    try {
      await FlutterBluePlus.stopScan();
      await device.connect(
        license: License.free,
        autoConnect: false,
        timeout: const Duration(seconds: 8),
      );
    } catch (_) {
      // Some devices are already connected or reject GATT connection; keep
      // the selected device so the app can use it as the biometric source.
    }

    await _saveSettings(
      _settings.copyWith(
        dataSource: 'bluetooth',
        bluetoothDeviceName: name,
        bluetoothDeviceId: id,
      ),
    );

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop();
    _showMessage('Подключено: $name');
  }

  Future<void> _disconnectBluetoothDevice() async {
    await _saveSettings(
      _settings.copyWith(
        dataSource: 'manual',
        bluetoothDeviceName: '',
        bluetoothDeviceId: '',
      ),
    );
    _showMessage('Bluetooth устройство отключено');
  }

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: _localProfile.name);
    final ageController = TextEditingController(
      text: _localProfile.age?.toString() ?? '',
    );
    var gender = _localProfile.gender;

    final result = await showDialog<LocalUserProfile>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF24202A),
              title: const Text(
                'Профиль',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Stem',
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildProfileTextField(
                    controller: nameController,
                    label: 'Имя',
                  ),
                  const SizedBox(height: 12),
                  _buildProfileTextField(
                    controller: ageController,
                    label: 'Возраст',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: gender,
                    dropdownColor: const Color(0xFF24202A),
                    decoration: _profileInputDecoration('Пол'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Stem',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Не указан',
                        child: Text('Не указан'),
                      ),
                      DropdownMenuItem(
                        value: 'Женский',
                        child: Text('Женский'),
                      ),
                      DropdownMenuItem(
                        value: 'Мужской',
                        child: Text('Мужской'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setDialogState(() {
                        gender = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Отмена'),
                ),
                TextButton(
                  onPressed: () {
                    final age = int.tryParse(ageController.text.trim());
                    Navigator.of(context).pop(
                      _localProfile.copyWith(
                        name: nameController.text.trim(),
                        age: age,
                        clearAge: age == null,
                        gender: gender,
                      ),
                    );
                  },
                  child: const Text('Сохранить'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    ageController.dispose();

    if (result == null) {
      return;
    }

    await _saveProfile(result);
  }

  Widget _buildProfileTextField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white, fontFamily: 'Stem'),
      decoration: _profileInputDecoration(label),
    );
  }

  InputDecoration _profileInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Colors.white.withOpacity(0.62),
        fontFamily: 'Stem',
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.18)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFC58BFF)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(child: _buildBackgroundBlobs(size)),
          ),
          SafeArea(
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 144),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 34),
                        const Text(
                          'Настройки',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 28),
                        _buildSectionTitle('Профиль пользователя'),
                        _buildProfileCard(),
                        const SizedBox(height: 24),
                        _buildSectionTitle('Уведомления'),
                        _buildNotificationCard(),
                        const SizedBox(height: 24),
                        _buildSectionTitle('Источник данных'),
                        _buildBiometricSourceCard(),
                        const SizedBox(height: 24),
                        _buildSectionTitle('Релаксация'),
                        _buildRelaxationCard(),
                        const SizedBox(height: 24),
                        _buildSectionTitle('Данные'),
                        _buildPrivacyCard(),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 18,
                  child: _buildBottomNavigation(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontFamily: 'Stem',
          fontWeight: FontWeight.w500,
          height: 1.0,
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    final profileName = _localProfile.name.trim().isEmpty
        ? 'Профиль пользователя'
        : _localProfile.name.trim();
    final profileDescription = _localProfile.email == null
        ? 'Локальный профиль'
        : 'Аккаунт через почту';

    return _buildGlassCard(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFC58BFF),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFC58BFF).withOpacity(0.35),
                      blurRadius: 32,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: Color(0xFF1E1725),
                  size: 34,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profileName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      profileDescription,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.72),
                        fontSize: 14,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildDataRow('Фото профиля', 'Не добавлено'),
          _buildDataRow('Возраст и пол', _profileAgeAndGenderLabel()),
          if (_localProfile.email != null)
            _buildDataRow('Почта', _localProfile.email!),
          _buildDataRow(
            'Базовый пульс',
            '${widget.userProfile.baselineHeartRate.round()} уд/мин',
          ),
          _buildDataRow(
            'Норма сна',
            '${_formatDecimal(widget.userProfile.baselineSleepHours)} ч',
          ),
          _buildDataRow(
            'Норма шагов',
            _formatSteps(widget.userProfile.baselineSteps),
          ),
          const SizedBox(height: 10),
          _buildActionRow(
            title: _localProfile.isCreated
                ? 'Редактировать профиль'
                : 'Создать профиль',
            value: 'Открыть',
            onTap: _editProfile,
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard() {
    return _buildGlassCard(
      child: Column(
        children: [
          _buildSwitchRow(
            title: 'Уведомления',
            subtitle: 'Включить или выключить напоминания',
            value: _settings.notificationsEnabled,
            onChanged: (value) {
              _saveSettings(_settings.copyWith(notificationsEnabled: value));
            },
          ),
          _buildActionRow(
            title: 'Ежедневное напоминание',
            value: _dailyReminderTime.format(context),
            onTap: _pickReminderTime,
          ),
          _buildSwitchRow(
            title: 'Высокий стресс',
            subtitle: 'Уведомлять при обнаружении высокого уровня',
            value: _settings.highStressNotificationsEnabled,
            onChanged: (value) {
              _saveSettings(
                _settings.copyWith(highStressNotificationsEnabled: value),
              );
            },
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildBiometricSourceCard() {
    final hasBluetoothDevice = _settings.bluetoothDeviceId.isNotEmpty;

    return _buildGlassCard(
      child: Column(
        children: [
          _buildDataRow('Режим данных', _dataSourceLabel),
          _buildDataRow('Bluetooth устройство', _bluetoothDeviceLabel),
          _buildActionRow(
            title: 'Сканирование устройства',
            value: 'Подключить',
            onTap: _openBluetoothScanner,
            isLast: !hasBluetoothDevice,
          ),
          if (hasBluetoothDevice)
            _buildActionRow(
              title: 'Отключить Bluetooth',
              value: 'Отключить',
              onTap: _disconnectBluetoothDevice,
              isLast: true,
            ),
        ],
      ),
    );
  }

  Widget _buildRelaxationCard() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Громкость аудио',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontFamily: 'Stem',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '${(_settings.audioVolume * 100).round()}%',
                style: const TextStyle(
                  color: Color(0xFFC58BFF),
                  fontSize: 17,
                  fontFamily: 'Stem',
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Theme(
            data: Theme.of(context).copyWith(
              sliderTheme: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                activeTrackColor: const Color(0xFFC58BFF),
                inactiveTrackColor: Colors.white.withOpacity(0.24),
                thumbColor: const Color(0xFFC58BFF),
                overlayColor: const Color(0xFFC58BFF).withOpacity(0.12),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
              ),
            ),
            child: Slider(
              value: _settings.audioVolume,
              min: 0,
              max: 1,
              onChanged: (value) {
                _saveSettings(_settings.copyWith(audioVolume: value));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyCard() {
    return _buildGlassCard(
      child: Column(
        children: [
          _buildDataRow(
            'Сохранённых измерений',
            _manualMeasurementsCount.toString(),
          ),
          _buildDataRow('Открытий практик', _practiceOpenCount.toString()),
          _buildDataRow(
            'Текущий стресс',
            '${widget.stressPrediction.stressPercent}%',
          ),
          const SizedBox(height: 10),
          _buildDangerButton(
            label: 'Очистить историю сеансов',
            onTap: _clearHistory,
          ),
          const SizedBox(height: 12),
          _buildDangerButton(
            label: 'Удалить аккаунт',
            onTap: _deleteLocalProfile,
            isDestructive: true,
          ),
          const SizedBox(height: 12),
          _buildDangerButton(label: 'Выйти из аккаунта', onTap: _signOut),
        ],
      ),
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildDataRow(String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.68),
                fontSize: 15,
                fontFamily: 'Stem',
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow({
    required String title,
    required String value,
    required VoidCallback onTap,
    bool isLast = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'Stem',
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFFC58BFF),
                fontSize: 15,
                fontFamily: 'Stem',
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontFamily: 'Stem',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.68),
                    fontSize: 14,
                    fontFamily: 'Stem',
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: const Color(0xFFC58BFF),
            activeTrackColor: const Color(0xFFC58BFF).withOpacity(0.35),
            inactiveThumbColor: Colors.white.withOpacity(0.82),
            inactiveTrackColor: Colors.white.withOpacity(0.18),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerButton({
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? const Color(0xFFFF9696) : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: isDestructive
              ? const Color(0xFFFF9696).withOpacity(0.10)
              : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: color.withOpacity(0.18)),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  String _formatDecimal(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1);
  }

  String _profileAgeAndGenderLabel() {
    final age = _localProfile.age;
    final gender = _localProfile.gender;

    if (age == null && gender == 'Не указан') {
      return 'Не указаны';
    }
    if (age == null) {
      return gender;
    }
    if (gender == 'Не указан') {
      return '$age лет';
    }
    return '$age лет · $gender';
  }

  String _formatSteps(double value) {
    final steps = value.round().toString();
    final chars = steps.split('').reversed.toList();
    final chunks = <String>[];

    for (int i = 0; i < chars.length; i += 3) {
      chunks.add(chars.skip(i).take(3).join());
    }

    return chunks
        .map((chunk) => chunk.split('').reversed.join())
        .toList()
        .reversed
        .join(' ');
  }

  Widget _buildBackgroundBlobs(Size size) {
    return Stack(
      children: [
        AnimatedBuilder(
          animation: Listenable.merge([_b1x, _b1y]),
          builder: (context, child) {
            final x =
                size.width * 0.5 + sin(_b1x.value * 2 * pi) * size.width * 0.4;
            final y =
                size.height * 0.25 +
                sin(_b1y.value * 2 * pi) * size.height * 0.2;
            final t = (sin(_b1x.value * 2 * pi) + 1) / 2;
            final color = Color.lerp(
              const Color.fromARGB(255, 203, 151, 255),
              const Color.fromARGB(255, 140, 95, 255),
              t,
            )!.withValues(alpha: 0.2);

            return Positioned(
              left: x - 300,
              top: y - 300,
              child: CustomPaint(
                size: const Size(600, 600),
                painter: _BlobPainter(color: color, sigma: 65),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: Listenable.merge([_b2x, _b2y]),
          builder: (context, child) {
            final x =
                size.width * 0.3 + sin(_b2x.value * 2 * pi) * size.width * 0.38;
            final y =
                size.height * 0.6 +
                sin(_b2y.value * 2 * pi) * size.height * 0.22;
            final t = (sin(_b2x.value * 2 * pi) + 1) / 2;
            final color = Color.lerp(
              const Color.fromARGB(255, 124, 79, 191),
              const Color.fromARGB(255, 169, 112, 255),
              t,
            )!.withValues(alpha: 0.2);

            return Positioned(
              left: x - 220,
              top: y - 220,
              child: CustomPaint(
                size: const Size(440, 440),
                painter: _BlobPainter(color: color, sigma: 55),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: Listenable.merge([_b3x, _b3y]),
          builder: (context, child) {
            final x =
                size.width * 0.7 + sin(_b3x.value * 2 * pi) * size.width * 0.3;
            final y =
                size.height * 0.5 +
                sin(_b3y.value * 2 * pi) * size.height * 0.25;
            final t = (sin(_b3x.value * 2 * pi) + 1) / 2;
            final color = Color.lerp(
              const Color.fromARGB(255, 97, 48, 170),
              const Color.fromARGB(255, 187, 128, 255),
              t,
            )!.withValues(alpha: 0.2);

            return Positioned(
              left: x - 150,
              top: y - 150,
              child: CustomPaint(
                size: const Size(300, 300),
                painter: _BlobPainter(color: color, sigma: 45),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: const Color(0xFF3A3A3A).withOpacity(0.58),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withOpacity(0.18),
              width: 1.1,
            ),
            gradient: LinearGradient(
              begin: const Alignment(-0.7, -1.0),
              end: const Alignment(0.9, 1.0),
              colors: [
                Colors.white.withOpacity(0.12),
                Colors.white.withOpacity(0.05),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_navItems.length, (index) {
              final selected = index == _selectedNavItem;
              final item = _navItems[index];

              return GestureDetector(
                onTap: () => _handleNavTap(index),
                child: SvgPicture.asset(
                  item.asset,
                  width: 34,
                  height: 34,
                  colorFilter: ColorFilter.mode(
                    selected
                        ? const Color(0xFFC58BFF)
                        : Colors.white.withOpacity(0.92),
                    BlendMode.srcIn,
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String asset;

  const _NavItem({required this.asset});
}

class _BlobPainter extends CustomPainter {
  final Color color;
  final double sigma;

  const _BlobPainter({required this.color, required this.sigma});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width * 0.68,
        height: size.height * 0.72,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) {
    return color != oldDelegate.color || sigma != oldDelegate.sigma;
  }
}
