import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/conversion_options.dart';

class MediaInfo {
  final Duration? duration;
  final String? resolution;
  final String? codec;
  final int? fileSizeBytes;

  const MediaInfo({
    this.duration,
    this.resolution,
    this.codec,
    this.fileSizeBytes,
  });
}

class ConversionProgress {
  final double percent; // 0.0 – 1.0
  final String currentTime;
  final String logLine;
  final bool isDone;
  final bool hasError;
  final String? errorMessage;

  const ConversionProgress({
    required this.percent,
    required this.currentTime,
    required this.logLine,
    this.isDone = false,
    this.hasError = false,
    this.errorMessage,
  });
}

class FfmpegService {
  static FfmpegService? _instance;
  static FfmpegService get instance => _instance ??= FfmpegService._();
  FfmpegService._();

  String? _ffmpegPath;
  Process? _currentProcess;

  /// Extracts the bundled FFmpeg binary to the app support directory.
  /// Must be called once before using [convert] or [getMediaInfo].
  Future<String> extractFfmpeg() async {
    if (_ffmpegPath != null && File(_ffmpegPath!).existsSync()) {
      return _ffmpegPath!;
    }

    final supportDir = await getApplicationSupportDirectory();
    final ffmpegDir = Directory(p.join(supportDir.path, 'ffmpeg_bin'));
    if (!ffmpegDir.existsSync()) {
      await ffmpegDir.create(recursive: true);
    }

    final ffmpegFile = File(p.join(ffmpegDir.path, 'ffmpeg'));
    // Extract fresh if not already there or zero-size
    if (!ffmpegFile.existsSync() || ffmpegFile.lengthSync() < 1000) {
      final data = await rootBundle.load('assets/ffmpeg/ffmpeg');
      await ffmpegFile.writeAsBytes(data.buffer.asUint8List(), flush: true);
      await Process.run('chmod', ['+x', ffmpegFile.path]);
    }

    _ffmpegPath = ffmpegFile.path;
    return ffmpegFile.path;
  }

  /// Probe a video file for metadata (duration, resolution, codec).
  Future<MediaInfo> getMediaInfo(String inputPath) async {
    final ffmpeg = await extractFfmpeg();
    final result = await Process.run(
      ffmpeg,
      ['-i', inputPath, '-hide_banner'],
      stderrEncoding: utf8,
    );
    final output = result.stderr as String;

    // Parse duration: "Duration: HH:MM:SS.ms"
    Duration? duration;
    final durationMatch =
        RegExp(r'Duration:\s+(\d+):(\d+):(\d+)\.(\d+)').firstMatch(output);
    if (durationMatch != null) {
      duration = Duration(
        hours: int.parse(durationMatch.group(1)!),
        minutes: int.parse(durationMatch.group(2)!),
        seconds: int.parse(durationMatch.group(3)!),
        milliseconds: int.parse(durationMatch.group(4)!) * 10,
      );
    }

    // Parse resolution: "1920x1080"
    String? resolution;
    final resolutionMatch = RegExp(r'(\d{2,5})x(\d{2,5})').firstMatch(output);
    if (resolutionMatch != null) {
      resolution = '${resolutionMatch.group(1)}×${resolutionMatch.group(2)}';
    }

    // Parse codec: "Video: h264"
    String? codec;
    final codecMatch = RegExp(r'Video: (\w+)').firstMatch(output);
    if (codecMatch != null) {
      codec = codecMatch.group(1)!.toUpperCase();
    }

    final fileSize =
        File(inputPath).existsSync() ? File(inputPath).lengthSync() : null;

    return MediaInfo(
      duration: duration,
      resolution: resolution,
      codec: codec,
      fileSizeBytes: fileSize,
    );
  }

  /// Converts [inputPath] using [options], writing to [outputPath].
  /// Yields [ConversionProgress] events on [progressStream].
  Stream<ConversionProgress> convert({
    required String inputPath,
    required String outputPath,
    required ConversionOptions options,
    Duration? totalDuration,
  }) {
    final controller = StreamController<ConversionProgress>();

    _runConversion(
      controller: controller,
      inputPath: inputPath,
      outputPath: outputPath,
      options: options,
      totalDuration: totalDuration,
    );

    return controller.stream;
  }

  Future<void> _runConversion({
    required StreamController<ConversionProgress> controller,
    required String inputPath,
    required String outputPath,
    required ConversionOptions options,
    Duration? totalDuration,
  }) async {
    try {
      final ffmpeg = await extractFfmpeg();
      final args = options.buildFfmpegArgs(inputPath, outputPath);

      // Add progress flag
      final enrichedArgs = [
        ...args.sublist(0, args.length - 1), // all except output path
        '-progress', 'pipe:2', // write progress to stderr
        args.last, // output path
      ];

      _currentProcess = await Process.start(ffmpeg, enrichedArgs);

      Duration parsedTotal = totalDuration ?? Duration.zero;

      _currentProcess!.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
        (line) {
          // Parse progress output from -progress pipe:2
          double percent = 0.0;
          String timeStr = '';

          if (line.startsWith('out_time_ms=')) {
            final ms = int.tryParse(line.split('=').last.trim()) ?? 0;
            final elapsed = Duration(microseconds: ms);
            timeStr = _formatDuration(elapsed);
            if (parsedTotal.inMicroseconds > 0) {
              percent = (elapsed.inMicroseconds / parsedTotal.inMicroseconds)
                  .clamp(0.0, 1.0);
            }
            if (!controller.isClosed) {
              controller.add(ConversionProgress(
                percent: percent,
                currentTime: timeStr,
                logLine: 'Processing: $timeStr',
              ));
            }
          } else if (line.startsWith('Duration:')) {
            // Parse total duration from stderr if not provided
            final match = RegExp(r'Duration:\s+(\d+):(\d+):(\d+)\.(\d+)')
                .firstMatch(line);
            if (match != null && parsedTotal == Duration.zero) {
              parsedTotal = Duration(
                hours: int.parse(match.group(1)!),
                minutes: int.parse(match.group(2)!),
                seconds: int.parse(match.group(3)!),
                milliseconds: int.parse(match.group(4)!) * 10,
              );
            }
          } else if (line.trim().isNotEmpty &&
              !line.startsWith('progress=') &&
              !line.startsWith('fps=') &&
              !line.startsWith('stream_') &&
              !line.startsWith('total_size=') &&
              !line.startsWith('out_time=') &&
              !line.startsWith('dup_frames=') &&
              !line.startsWith('drop_frames=') &&
              !line.startsWith('speed=') &&
              !line.startsWith('bitrate=') &&
              !line.startsWith('out_time_us=')) {
            if (!controller.isClosed) {
              controller.add(ConversionProgress(
                percent: percent,
                currentTime: timeStr,
                logLine: line,
              ));
            }
          }
        },
        onDone: () async {
          final exitCode = await _currentProcess!.exitCode;
          if (!controller.isClosed) {
            if (exitCode == 0) {
              controller.add(const ConversionProgress(
                percent: 1.0,
                currentTime: '',
                logLine: 'Conversion complete!',
                isDone: true,
              ));
            } else {
              controller.add(ConversionProgress(
                percent: 0.0,
                currentTime: '',
                logLine: 'FFmpeg exited with code $exitCode',
                hasError: true,
                errorMessage: 'FFmpeg exited with code $exitCode',
              ));
            }
            await controller.close();
          }
        },
      );
    } catch (e) {
      if (!controller.isClosed) {
        controller.add(ConversionProgress(
          percent: 0.0,
          currentTime: '',
          logLine: 'Error: $e',
          hasError: true,
          errorMessage: e.toString(),
        ));
        await controller.close();
      }
    }
  }

  void cancelConversion() {
    _currentProcess?.kill(ProcessSignal.sigterm);
    _currentProcess = null;
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

extension FileSizeFormat on int {
  String get asSizeString {
    if (this < 1024) return '${this}B';
    if (this < 1024 * 1024) return '${(this / 1024).toStringAsFixed(1)} KB';
    if (this < 1024 * 1024 * 1024) {
      return '${(this / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(this / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
