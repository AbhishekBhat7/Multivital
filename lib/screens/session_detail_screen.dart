import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/strings.dart';
import '../database/database_helper.dart';
import '../models/session_model.dart';
import '../services/bluetooth_service.dart';
import '../utils/csv_exporter.dart';
import '../utils/helpers.dart';
import '../widgets/live_chart.dart';
import '../widgets/section_title.dart';

class SessionDetailScreen extends StatefulWidget {
  final RecordedSession session;

  const SessionDetailScreen({super.key, required this.session});

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  bool _timelineColumnsView = true;

  // ── Playback State ──
  bool _isPlaying = false;
  double _playbackSeconds = 0.0;
  double _totalSeconds = 0.0;
  double _playbackSpeed = 1.0;
  Timer? _playbackTimer;

  // Table horizontal scrolling
  final ScrollController _tableScrollController = ScrollController();
  int _activeSnapshotIndex = -1;

  @override
  void initState() {
    super.initState();
    _initPlaybackTiming();
  }

  void _initPlaybackTiming() {
    final s = widget.session;
    if (s.durationSeconds > 0) {
      _totalSeconds = s.durationSeconds.toDouble();
    } else {
      final points = _getEffectiveSessionPoints();
      if (points.isNotEmpty) {
        final firstTime = points.first.time;
        final lastTime = points.last.time;
        final diff = (lastTime.millisecondsSinceEpoch -
                firstTime.millisecondsSinceEpoch) /
            1000.0;
        _totalSeconds = diff > 0 ? diff : 1.0;
      } else {
        final diff = (s.endTime.millisecondsSinceEpoch -
                s.startTime.millisecondsSinceEpoch) /
            1000.0;
        _totalSeconds = diff > 0 ? diff : 1.0;
      }
    }
    if (_totalSeconds <= 0) _totalSeconds = 1.0;
    _playbackSeconds = _totalSeconds; // default: full view
  }

  /// Filters out any points before session start time (from legacy pre-recording buffers)
  List<LivePoint> _getEffectiveSessionPoints() {
    final s = widget.session;
    if (s.graphData.isEmpty) return [];
    final validPoints = s.graphData
        .where((p) => !p.time
            .isBefore(s.startTime.subtract(const Duration(milliseconds: 200))))
        .toList();
    return validPoints.isNotEmpty ? validPoints : s.graphData;
  }

  @override
  void dispose() {
    _playbackTimer?.cancel();
    _tableScrollController.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _pausePlayback();
    } else {
      _startPlayback();
    }
  }

  void _startPlayback() {
    if (_playbackSeconds >= _totalSeconds) {
      _playbackSeconds = 0.0;
    }
    setState(() => _isPlaying = true);

    _playbackTimer?.cancel();
    const intervalMs = 40; // 25 fps smooth playback
    _playbackTimer =
        Timer.periodic(const Duration(milliseconds: intervalMs), (timer) {
      setState(() {
        _playbackSeconds += (intervalMs / 1000.0) * _playbackSpeed;

        if (_playbackSeconds >= _totalSeconds) {
          _playbackSeconds = _totalSeconds;
          _isPlaying = false;
          _playbackTimer?.cancel();
          _playbackTimer = null;
        }

        _updateActiveSnapshotAndScroll();
      });
    });
  }

  void _pausePlayback() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
    setState(() => _isPlaying = false);
  }

  void _seekTo(double seconds) {
    setState(() {
      _playbackSeconds = seconds.clamp(0.0, _totalSeconds);
      _updateActiveSnapshotAndScroll();
    });
  }

  void _resetToFullView() {
    _pausePlayback();
    setState(() {
      _playbackSeconds = _totalSeconds;
      _activeSnapshotIndex = -1;
    });
  }

  void _updateActiveSnapshotAndScroll() {
    final s = widget.session;
    if (s.vitalsHistory.isEmpty) return;

    final sessionStartTime = s.startTime;
    final currentTargetTime = sessionStartTime.add(
      Duration(milliseconds: (_playbackSeconds * 1000).toInt()),
    );

    int activeIdx = -1;
    for (int i = 0; i < s.vitalsHistory.length; i++) {
      if (s.vitalsHistory[i].timestamp.isBefore(currentTargetTime) ||
          s.vitalsHistory[i].timestamp.isAtSameMomentAs(currentTargetTime)) {
        activeIdx = i;
      } else {
        break;
      }
    }

    if (activeIdx == -1 && s.vitalsHistory.isNotEmpty) {
      activeIdx = 0;
    }

    if (activeIdx != _activeSnapshotIndex) {
      _activeSnapshotIndex = activeIdx;

      // Auto-scroll the table to bring active column into view next to fixed parameter column
      if (_tableScrollController.hasClients && _activeSnapshotIndex >= 0) {
        final targetOffset = (_activeSnapshotIndex * 78.0) - 78.0;
        final maxScroll = _tableScrollController.position.maxScrollExtent;
        final clamped = targetOffset.clamp(0.0, maxScroll);
        _tableScrollController.animateTo(
          clamped,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  /// Slice of graphData to display based on playback position
  List<LivePoint> _getVisibleGraphPoints() {
    final s = widget.session;
    final points = _getEffectiveSessionPoints();
    if (points.isEmpty) return [];

    // If showing full static view (not playing and at end)
    if (!_isPlaying && _playbackSeconds >= _totalSeconds) {
      return points;
    }

    final currentPlaybackTime = s.startTime.add(
      Duration(milliseconds: (_playbackSeconds * 1000).toInt()),
    );

    // Find all points up to current playback time
    final pointsUpToNow = points
        .where((p) => !p.time.isAfter(currentPlaybackTime))
        .toList();

    if (pointsUpToNow.isEmpty) {
      return [points.first];
    }

    // Dynamic sweep window of up to 60 points for authentic live movement
    if (pointsUpToNow.length > 60) {
      return pointsUpToNow.sublist(pointsUpToNow.length - 60);
    }

    return pointsUpToNow;
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Session'),
        content: const Text(
          'Are you sure you want to permanently delete this recorded session?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && widget.session.id != null) {
      await DatabaseHelper.instance.deleteSession(widget.session.id!);
      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final visiblePoints = _getVisibleGraphPoints();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Download CSV File',
            onPressed: () => CsvExporter.exportAndSave(s, context),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Session',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Metadata Overview Card
            _buildOverviewCard(s),
            const SizedBox(height: 14),

            // Playback Controls Bar
            _buildPlaybackControlsCard(),
            const SizedBox(height: 14),

            // Recorded ECG Graph
            const SectionTitle(title: AppStrings.recordedEcgTitle),
            SizedBox(
              height: 240,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 12),
                child: visiblePoints.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.timeline,
                                size: 48, color: AppColors.textHint),
                            const SizedBox(height: 8),
                            Text(
                              'No points at this playback position',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                    : LiveChart(data: visiblePoints),
              ),
            ),
            const SizedBox(height: 18),

            // Vitals & ECG Parameters Table Section
            Row(
              children: [
                const Expanded(
                  child: SectionTitle(title: AppStrings.recordedVitalsTitle),
                ),
                if (_isPlaying)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sync,
                            size: 12, color: AppColors.primaryDark),
                        SizedBox(width: 4),
                        Text(
                          'Syncing...',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 6),
                IconButton(
                  icon: Icon(
                    _timelineColumnsView
                        ? Icons.table_chart
                        : Icons.view_column,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  tooltip: _timelineColumnsView
                      ? 'Switch to Row-by-Row Log'
                      : 'Switch to Timeline Columns',
                  onPressed: () {
                    setState(() {
                      _timelineColumnsView = !_timelineColumnsView;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Table Content
            if (s.vitalsHistory.isEmpty)
              Card(
                color: AppColors.white,
                elevation: 1,
                child: const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No vitals or ECG parameters recorded during this session.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
              )
            else if (_timelineColumnsView)
              _buildTimelineMatrixTable(s.vitalsHistory)
            else
              _buildStandardLogTable(s.vitalsHistory),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaybackControlsCard() {
    final currentSec = _playbackSeconds.clamp(0.0, _totalSeconds);

    return Card(
      color: AppColors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                // Play / Pause Button
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                  tooltip: _isPlaying ? 'Pause' : 'Play',
                  onPressed: _togglePlayPause,
                ),
                const SizedBox(width: 8),

                // Replay / Reset
                IconButton(
                  icon: const Icon(Icons.replay),
                  tooltip: 'Reset to Start',
                  onPressed: () => _seekTo(0.0),
                ),
                IconButton(
                  icon: const Icon(Icons.fullscreen),
                  tooltip: 'View Full Waveform',
                  onPressed: _resetToFullView,
                ),

                const Spacer(),

                // Speed Selector (1x, 2x, 4x)
                DropdownButtonHideUnderline(
                  child: DropdownButton<double>(
                    value: _playbackSpeed,
                    items: const [
                      DropdownMenuItem(value: 0.5, child: Text('0.5x')),
                      DropdownMenuItem(value: 1.0, child: Text('1.0x')),
                      DropdownMenuItem(value: 2.0, child: Text('2.0x')),
                      DropdownMenuItem(value: 4.0, child: Text('4.0x')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _playbackSpeed = val);
                      }
                    },
                  ),
                ),

                // Time Indicator
                Text(
                  '${Helpers.formatDuration(currentSec.toInt())} / ${Helpers.formatDuration(_totalSeconds.toInt())}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),

            // Timeline Slider
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: Colors.grey.shade300,
                thumbColor: AppColors.primaryDark,
              ),
              child: Slider(
                value: currentSec,
                min: 0.0,
                max: _totalSeconds,
                onChanged: (val) => _seekTo(val),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewCard(RecordedSession s) {
    return Card(
      color: AppColors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primaryLight.withOpacity(0.4),
                  child: const Icon(
                    Icons.history,
                    color: AppColors.primaryDark,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Helpers.formatDateTime(s.startTime),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ended: ${Helpers.formatTime(s.endTime)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withOpacity(0.12),
                    foregroundColor: AppColors.primaryDark,
                    elevation: 0,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.file_download_outlined, size: 14),
                  label: const Text(
                    'Download CSV',
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => CsvExporter.exportAndSave(s, context),
                ),
              ],
            ),
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricSummary(
                  icon: Icons.show_chart,
                  label: 'ECG Points',
                  value: '${s.graphData.length}',
                  color: AppColors.primary,
                ),
                _buildMetricSummary(
                  icon: Icons.table_rows,
                  label: 'Snapshots',
                  value: '${s.vitalsHistory.length}',
                  color: AppColors.extraTileColor,
                ),
                _buildMetricSummary(
                  icon: Icons.timer_outlined,
                  label: 'Duration',
                  value: Helpers.formatDuration(s.durationSeconds),
                  color: Colors.blueGrey,
                ),
                _buildMetricSummary(
                  icon: Icons.favorite,
                  label: 'Avg HR',
                  value: _computeAvgHr(s.vitalsHistory),
                  color: Colors.redAccent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricSummary({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style:
              const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  String _computeAvgHr(List<SessionVitalSnapshot> history) {
    if (history.isEmpty) return '--';
    int sum = 0;
    int count = 0;
    for (var snap in history) {
      if (snap.vitals.isNotEmpty) {
        final val = int.tryParse(snap.vitals[0]);
        if (val != null && val > 0) {
          sum += val;
          count++;
        }
      }
    }
    if (count == 0) return '--';
    return '${(sum / count).round()} bpm';
  }

  /// Layout with fixed Parameter column & horizontally scrollable timestamps
  Widget _buildTimelineMatrixTable(List<SessionVitalSnapshot> history) {
    final List<Map<String, dynamic>> parameterDefinitions = [
      {
        'label': 'HR',
        'unit': 'bpm',
        'type': 'vital',
        'index': 0,
        'color': AppColors.vitalTileColor
      },
      {
        'label': 'SpO2',
        'unit': '%',
        'type': 'vital',
        'index': 1,
        'color': AppColors.vitalTileColor
      },
      {
        'label': 'RR',
        'unit': 'brpm',
        'type': 'vital',
        'index': 2,
        'color': AppColors.vitalTileColor
      },
      {
        'label': 'Body Temp',
        'unit': '°C',
        'type': 'vital',
        'index': 3,
        'color': AppColors.vitalTileColor
      },
      {
        'label': 'HRV',
        'unit': 'ms',
        'type': 'vital',
        'index': 4,
        'color': AppColors.vitalTileColor
      },
      {
        'label': 'BP',
        'unit': 'mmHg',
        'type': 'vital',
        'index': 5,
        'color': AppColors.vitalTileColor
      },
      {
        'label': 'PR_ms',
        'unit': 'ms',
        'type': 'extra',
        'index': 0,
        'color': AppColors.extraTileColor
      },
      {
        'label': 'QRS_ms',
        'unit': 'ms',
        'type': 'extra',
        'index': 1,
        'color': AppColors.extraTileColor
      },
      {
        'label': 'Q_ms',
        'unit': 'ms',
        'type': 'extra',
        'index': 2,
        'color': AppColors.extraTileColor
      },
      {
        'label': 'QT_ms',
        'unit': 'ms',
        'type': 'extra',
        'index': 3,
        'color': AppColors.extraTileColor
      },
      {
        'label': 'QTc_ms',
        'unit': 'ms',
        'type': 'extra',
        'index': 4,
        'color': AppColors.extraTileColor
      },
    ];

    const double colWidth = 78.0;
    const double headerHeight = 44.0;
    const double rowHeight = 40.0;
    const double paramWidth = 135.0;

    return Card(
      color: AppColors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Fixed Parameter Column (Pinned on Left) ──
            Container(
              width: paramWidth,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  right: BorderSide(color: Colors.grey.shade300, width: 1.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Container(
                    height: headerHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.centerLeft,
                    color: AppColors.primary.withOpacity(0.08),
                    child: const Text(
                      'Parameter',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const Divider(
                      height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
                  // Fixed Parameter Rows
                  ...parameterDefinitions.map((param) {
                    final label = param['label'] as String;
                    final unit = param['unit'] as String;
                    final color = param['color'] as Color;

                    return Container(
                      height: rowHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.centerLeft,
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom:
                              BorderSide(color: Color(0xFFF0F0F0), width: 1),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              unit.isNotEmpty ? '$label ($unit)' : label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 11.5,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

            // ── Horizontally Scrollable Timestamp Columns ──
            Expanded(
              child: SingleChildScrollView(
                controller: _tableScrollController,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Timestamps Header Row
                    Container(
                      height: headerHeight,
                      color: AppColors.primary.withOpacity(0.08),
                      child: Row(
                        children: history.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final snapshot = entry.value;
                          final isActive = idx == _activeSnapshotIndex;

                          return Container(
                            width: colWidth,
                            alignment: Alignment.center,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 3),
                              decoration: isActive
                                  ? BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(4),
                                    )
                                  : null,
                              child: Text(
                                Helpers.formatTime(snapshot.timestamp),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isActive
                                      ? Colors.white
                                      : AppColors.primaryDark,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const Divider(
                        height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

                    // Data Rows
                    ...parameterDefinitions.map((param) {
                      final isVital = param['type'] == 'vital';
                      final idx = param['index'] as int;

                      return Container(
                        height: rowHeight,
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom:
                                BorderSide(color: Color(0xFFF0F0F0), width: 1),
                          ),
                        ),
                        child: Row(
                          children: history.asMap().entries.map((entry) {
                            final colIdx = entry.key;
                            final snapshot = entry.value;
                            final isActive = colIdx == _activeSnapshotIndex;

                            String value = AppStrings.defaultValue;
                            if (isVital) {
                              if (idx < snapshot.vitals.length) {
                                value = snapshot.vitals[idx];
                              }
                            } else {
                              if (idx < snapshot.extras.length) {
                                value = snapshot.extras[idx];
                              }
                            }
                            if (value.trim().isEmpty) {
                              value = AppStrings.defaultValue;
                            }

                            return Container(
                              width: colWidth,
                              alignment: Alignment.center,
                              color: isActive
                                  ? AppColors.primary.withOpacity(0.10)
                                  : null,
                              child: Text(
                                value,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isActive
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isActive
                                      ? AppColors.primaryDark
                                      : (value == AppStrings.defaultValue
                                          ? AppColors.textHint
                                          : AppColors.textPrimary),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandardLogTable(List<SessionVitalSnapshot> history) {
    return Card(
      color: AppColors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              AppColors.primary.withOpacity(0.08),
            ),
            columnSpacing: 14,
            horizontalMargin: 10,
            headingRowHeight: 44,
            dataRowMinHeight: 38,
            dataRowMaxHeight: 42,
            columns: [
              const DataColumn(
                label: Text(
                  'Time',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    fontSize: 11.5,
                  ),
                ),
              ),
              ...AppStrings.vitalLabels.map(
                (l) => DataColumn(
                  label: Text(
                    l,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.vitalTileColor,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
              ...AppStrings.extraLabels.map(
                (l) => DataColumn(
                  label: Text(
                    l,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.extraTileColor,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
            ],
            rows: history.asMap().entries.map((entry) {
              final idx = entry.key;
              final snapshot = entry.value;
              final isActive = idx == _activeSnapshotIndex;

              return DataRow(
                color: isActive
                    ? WidgetStateProperty.all(
                        AppColors.primary.withOpacity(0.12))
                    : null,
                cells: [
                  DataCell(
                    Text(
                      Helpers.formatTime(snapshot.timestamp),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            isActive ? FontWeight.bold : FontWeight.w600,
                        color: isActive
                            ? AppColors.primaryDark
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  ...List.generate(6, (i) {
                    final v = i < snapshot.vitals.length
                        ? snapshot.vitals[i]
                        : AppStrings.defaultValue;
                    return DataCell(
                      Text(
                        v.isEmpty ? AppStrings.defaultValue : v,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isActive
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    );
                  }),
                  ...List.generate(5, (i) {
                    final e = i < snapshot.extras.length
                        ? snapshot.extras[i]
                        : AppStrings.defaultValue;
                    return DataCell(
                      Text(
                        e.isEmpty ? AppStrings.defaultValue : e,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isActive
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    );
                  }),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
