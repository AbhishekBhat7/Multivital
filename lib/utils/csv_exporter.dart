import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../constants/colors.dart';
import '../constants/strings.dart';
import '../models/session_model.dart';
import 'helpers.dart';

class CsvExporter {
  CsvExporter._();

  static String generateCsv(RecordedSession session) {
    final buffer = StringBuffer();

    // ── Header / Metadata ──
    buffer.writeln('# MultiVital Monitor - Session Export');
    buffer.writeln('Session Title,"${session.title.replaceAll('"', '""')}"');
    buffer.writeln('Start Time,${session.startTime.toIso8601String()}');
    buffer.writeln('End Time,${session.endTime.toIso8601String()}');
    buffer.writeln('Duration (seconds),${session.durationSeconds}');
    buffer.writeln('Total Waveform Points,${session.graphData.length}');
    buffer.writeln('Total Vital Snapshots,${session.vitalsHistory.length}');
    buffer.writeln('');

    // ── Section 1: Vitals & ECG Parameters ──
    buffer.writeln('# SECTION 1: VITALS & ECG PARAMETERS');
    final vitalHeaders = [
      'Timestamp',
      ...AppStrings.vitalLabels.asMap().entries.map((e) =>
          '${e.value} (${AppStrings.vitalUnits[e.key]})'),
      ...AppStrings.extraLabels,
    ];
    buffer.writeln(vitalHeaders.join(','));

    for (final snap in session.vitalsHistory) {
      final row = <String>[
        Helpers.formatTime(snap.timestamp),
        ...List.generate(6, (i) {
          final v = i < snap.vitals.length ? snap.vitals[i] : '';
          return '"${v.replaceAll('"', '""')}"';
        }),
        ...List.generate(5, (i) {
          final e = i < snap.extras.length ? snap.extras[i] : '';
          return '"${e.replaceAll('"', '""')}"';
        }),
      ];
      buffer.writeln(row.join(','));
    }
    buffer.writeln('');

    // ── Section 2: ECG Waveform Points ──
    buffer.writeln('# SECTION 2: ECG WAVEFORM SAMPLES');
    buffer.writeln('Timestamp,Elapsed_Seconds,ECG_Value_mV');

    if (session.graphData.isNotEmpty) {
      final validPoints = session.graphData
          .where((p) => !p.time.isBefore(
              session.startTime.subtract(const Duration(milliseconds: 200))))
          .toList();
      final points = validPoints.isNotEmpty ? validPoints : session.graphData;
      final startMs = points.first.time.millisecondsSinceEpoch;
      for (final pt in points) {
        final elapsed = (pt.time.millisecondsSinceEpoch - startMs) / 1000.0;
        buffer.writeln(
          '${pt.time.toIso8601String()},${elapsed.toStringAsFixed(3)},${pt.value.toStringAsFixed(2)}',
        );
      }
    }

    return buffer.toString();
  }

  /// Locates the user's Downloads directory across platforms
  static Future<Directory> getDownloadsDirectory() async {
    try {
      if (Platform.isMacOS || Platform.isLinux) {
        final home = Platform.environment['HOME'];
        if (home != null) {
          final downloads = Directory('$home/Downloads');
          if (downloads.existsSync()) return downloads;
        }
      } else if (Platform.isWindows) {
        final userProfile = Platform.environment['USERPROFILE'];
        if (userProfile != null) {
          final downloads = Directory('$userProfile\\Downloads');
          if (downloads.existsSync()) return downloads;
        }
      } else if (Platform.isAndroid) {
        final publicDownloads = Directory('/storage/emulated/0/Download');
        if (publicDownloads.existsSync()) return publicDownloads;
        final altDownloads = Directory('/sdcard/Download');
        if (altDownloads.existsSync()) return altDownloads;
      }
    } catch (_) {}

    // Fallback directory
    final dbDir = await getDatabasesPath();
    final parentDir = Directory(dbDir).parent;
    return parentDir.existsSync() ? parentDir : Directory(dbDir);
  }

  static Future<File?> exportAndSave(
    RecordedSession session,
    BuildContext context,
  ) async {
    try {
      final csvData = generateCsv(session);
      final downloadDir = await getDownloadsDirectory();

      final sanitized = session.title
          .replaceAll(RegExp(r'[^\w\s-]'), '_')
          .replaceAll(' ', '_');
      final fileName = '${sanitized}_${session.id ?? DateTime.now().millisecondsSinceEpoch}.csv';
      final filePath = p.join(downloadDir.path, fileName);

      final file = File(filePath);
      await file.writeAsString(csvData);

      // Also copy to clipboard for convenience
      await Clipboard.setData(ClipboardData(text: csvData));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primaryDark,
            duration: const Duration(seconds: 4),
            content: Row(
              children: [
                const Icon(Icons.download_done, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Downloaded CSV file successfully!',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        fileName,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: 'Details',
              textColor: Colors.amberAccent,
              onPressed: () {
                _showDownloadDetailsDialog(context, file, fileName, session, csvData);
              },
            ),
          ),
        );
      }

      return file;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return null;
    }
  }

  static void _showDownloadDetailsDialog(
    BuildContext context,
    File file,
    String fileName,
    RecordedSession session,
    String csvData,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.success),
            SizedBox(width: 8),
            Text('File Downloaded'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The file "$fileName" has been saved directly to your Downloads folder.',
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            const Text(
              'File Path:',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: SelectableText(
                file.path,
                style: const TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Contains: ${session.graphData.length} ECG points, ${session.vitalsHistory.length} vitals snapshots.',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (Platform.isMacOS)
            TextButton.icon(
              icon: const Icon(Icons.folder_open, size: 16),
              label: const Text('Show in Finder'),
              onPressed: () {
                try {
                  Process.run('open', ['-R', file.path]);
                } catch (_) {}
              },
            ),
          TextButton.icon(
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy CSV'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csvData));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('CSV copied to clipboard'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
