import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/strings.dart';
import '../services/bluetooth_service.dart';
import '../utils/helpers.dart';
import '../widgets/status_card.dart';
import '../widgets/live_chart.dart';
import '../widgets/vitals_grid.dart';
import '../widgets/extras_grid.dart';
import '../widgets/section_title.dart';
import 'profile_screen.dart';
import 'sessions_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final BleService _bleService = BleService();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _bleService.requestPermissions();
    _bleService.addListener(_onBleUpdate);
  }

  void _onBleUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _bleService.removeListener(_onBleUpdate);
    _bleService.dispose();
    super.dispose();
  }

  Future<void> _handleRecordToggle() async {
    if (!_bleService.isRecording) {
      _bleService.startRecording();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session recording started...'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      // Immediately freeze recording and lock duration so timer doesn't keep running while dialog is open!
      final recordedSecs = _bleService.recordingSeconds;
      _bleService.pauseRecordingForSave();

      // Show save dialog
      final defaultTitle =
          'Session ${Helpers.formatDate(DateTime.now())} ${Helpers.formatTime(DateTime.now())}';
      final textController = TextEditingController(text: defaultTitle);

      final save = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.save_outlined, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Save Session'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recorded duration: ${Helpers.formatDuration(recordedSecs)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                decoration: const InputDecoration(
                  labelText: 'Session Name',
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Discard'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save Session'),
            ),
          ],
        ),
      );

      if (save == true) {
        final title = textController.text.trim().isNotEmpty
            ? textController.text.trim()
            : defaultTitle;
        final saved = await _bleService.saveRecording(customTitle: title);
        if (mounted && saved != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(AppStrings.sessionSaved),
              action: SnackBarAction(
                label: 'View',
                textColor: Colors.amberAccent,
                onPressed: () {
                  setState(() => _currentIndex = 1);
                },
              ),
            ),
          );
        }
      } else {
        _bleService.discardRecording();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String title = AppStrings.appName;
    if (_currentIndex == 1) {
      title = AppStrings.sessionsTitle;
    } else if (_currentIndex == 2) {
      title = AppStrings.profileTitle;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: _currentIndex == 0
            ? [
                // Play / Pause Action Button in Top Bar
                IconButton(
                  icon: Icon(
                    _bleService.isPaused
                        ? Icons.play_arrow
                        : Icons.pause,
                    color: _bleService.isPaused
                        ? AppColors.pausedAmber
                        : null,
                  ),
                  tooltip: _bleService.isPaused
                      ? AppStrings.resume
                      : AppStrings.pause,
                  onPressed: _bleService.togglePause,
                ),

                // Record Action Button in Top Bar
                IconButton(
                  icon: Icon(
                    _bleService.isRecording
                        ? Icons.stop_circle
                        : Icons.fiber_manual_record,
                    color: AppColors.recordRed,
                  ),
                  tooltip: _bleService.isRecording
                      ? AppStrings.stopRecording
                      : AppStrings.record,
                  onPressed: _handleRecordToggle,
                ),

                // Bluetooth Connect / Disconnect
                IconButton(
                  icon: Icon(
                    _bleService.isConnected
                        ? Icons.bluetooth_connected
                        : Icons.bluetooth_searching,
                  ),
                  tooltip: _bleService.isConnected
                      ? 'Disconnect BLE'
                      : 'Scan for Device',
                  onPressed: _bleService.isConnected
                      ? _bleService.disconnect
                      : (_bleService.isScanning ? null : _bleService.startScan),
                ),
              ]
            : null,
      ),
      body: _buildCurrentBody(),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppColors.white,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: AppColors.navSelected,
        unselectedItemColor: AppColors.navUnselected,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.monitor_heart),
            label: 'Monitor',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'Sessions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentBody() {
    switch (_currentIndex) {
      case 0:
        return _buildMonitorTab();
      case 1:
        return RecordedSessionsScreen(
          onNavigateToMonitor: () => setState(() => _currentIndex = 0),
        );
      case 2:
        return const ProfileScreen();
      default:
        return _buildMonitorTab();
    }
  }

  Widget _buildMonitorTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status Card
          StatusCard(
            isConnected: _bleService.isConnected,
            status: _bleService.status,
          ),
          const SizedBox(height: 10),

          // Top Controls (Play / Pause, Record Session, Demo Toggle)
          _buildTopControlsCard(),
          const SizedBox(height: 14),

          // Live Signal
          const SectionTitle(title: AppStrings.liveSignalTitle),
          SizedBox(
            height: 240,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, right: 12),
              child: _bleService.liveData.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.timeline,
                              size: 48,
                              color: AppColors.textHint),
                          const SizedBox(height: 8),
                          Text(
                            AppStrings.waitingForData,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    )
                  : LiveChart(data: _bleService.liveData),
            ),
          ),
          const SizedBox(height: 20),

          // Vitals Grid
          const SectionTitle(title: AppStrings.vitalsTitle),
          const SizedBox(height: 6),
          VitalsGrid(vitals: _bleService.vitals),
          const SizedBox(height: 16),

          // Extras Grid
          const SectionTitle(title: AppStrings.extrasTitle),
          const SizedBox(height: 6),
          ExtrasGrid(extras: _bleService.extras),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildTopControlsCard() {
    final isRecording = _bleService.isRecording;
    final isPaused = _bleService.isPaused;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            // Play / Pause Button
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPaused
                      ? AppColors.pausedAmber
                      : AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                icon: Icon(
                  isPaused ? Icons.play_arrow : Icons.pause,
                  size: 18,
                ),
                label: Text(
                  isPaused ? AppStrings.resume : AppStrings.pause,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: _bleService.togglePause,
              ),
            ),
            const SizedBox(width: 8),

            // Record Session Button
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isRecording
                      ? AppColors.recordRed
                      : AppColors.recordBg,
                  foregroundColor: isRecording
                      ? Colors.white
                      : AppColors.recordRed,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: AppColors.recordRed.withOpacity(0.5),
                    ),
                  ),
                  elevation: 0,
                ),
                icon: Icon(
                  isRecording ? Icons.stop : Icons.fiber_manual_record,
                  size: 16,
                  color: isRecording ? Colors.white : AppColors.recordRed,
                ),
                label: Text(
                  isRecording
                      ? 'Stop (${Helpers.formatDuration(_bleService.recordingSeconds)})'
                      : 'Record Session',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: _handleRecordToggle,
              ),
            ),

            // Demo simulation button (handy for testing without hardware)
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(
                _bleService.isSimulating ? Icons.science : Icons.science_outlined,
                color: _bleService.isSimulating
                    ? AppColors.extraTileColor
                    : AppColors.textHint,
                size: 20,
              ),
              tooltip: _bleService.isSimulating
                  ? 'Stop Demo Simulation'
                  : 'Start Demo Simulation',
              onPressed: _bleService.toggleSimulation,
            ),
          ],
        ),
      ),
    );
  }
}
