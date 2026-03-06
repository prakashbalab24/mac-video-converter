enum OutputFormat {
  mp4,
  mkv,
  mov,
  avi,
  webm,
  gif,
}

extension OutputFormatExt on OutputFormat {
  String get label {
    switch (this) {
      case OutputFormat.mp4:
        return 'MP4';
      case OutputFormat.mkv:
        return 'MKV';
      case OutputFormat.mov:
        return 'MOV';
      case OutputFormat.avi:
        return 'AVI';
      case OutputFormat.webm:
        return 'WebM';
      case OutputFormat.gif:
        return 'GIF';
    }
  }

  String get extension {
    switch (this) {
      case OutputFormat.mp4:
        return 'mp4';
      case OutputFormat.mkv:
        return 'mkv';
      case OutputFormat.mov:
        return 'mov';
      case OutputFormat.avi:
        return 'avi';
      case OutputFormat.webm:
        return 'webm';
      case OutputFormat.gif:
        return 'gif';
    }
  }
}

enum VideoQuality {
  low,
  medium,
  high,
  original,
}

extension VideoQualityExt on VideoQuality {
  String get label {
    switch (this) {
      case VideoQuality.low:
        return 'Low · 480p';
      case VideoQuality.medium:
        return 'Medium · 720p';
      case VideoQuality.high:
        return 'High · 1080p';
      case VideoQuality.original:
        return 'Original';
    }
  }

  /// Returns ffmpeg scale + crf/quality flags
  List<String> ffmpegFlags(OutputFormat format) {
    if (format == OutputFormat.gif) {
      // GIF doesn't use CRF
      switch (this) {
        case VideoQuality.low:
          return ['-vf', 'scale=320:-1:flags=lanczos,fps=10'];
        case VideoQuality.medium:
          return ['-vf', 'scale=480:-1:flags=lanczos,fps=12'];
        case VideoQuality.high:
          return ['-vf', 'scale=720:-1:flags=lanczos,fps=15'];
        case VideoQuality.original:
          return ['-vf', 'fps=15'];
      }
    }

    switch (this) {
      case VideoQuality.low:
        return [
          '-vf',
          'scale=854:480:force_original_aspect_ratio=decrease',
          '-crf',
          '32',
        ];
      case VideoQuality.medium:
        return [
          '-vf',
          'scale=1280:720:force_original_aspect_ratio=decrease',
          '-crf',
          '23',
        ];
      case VideoQuality.high:
        return [
          '-vf',
          'scale=1920:1080:force_original_aspect_ratio=decrease',
          '-crf',
          '18',
        ];
      case VideoQuality.original:
        return [];
    }
  }
}

class ConversionOptions {
  final OutputFormat format;
  final VideoQuality quality;

  const ConversionOptions({
    required this.format,
    required this.quality,
  });

  /// Returns the complete list of ffmpeg output flags for this option
  List<String> buildFfmpegArgs(String inputPath, String outputPath) {
    final List<String> args = [
      '-i', inputPath,
      '-y', // overwrite without asking
    ];

    final qualityFlags = quality.ffmpegFlags(format);
    args.addAll(qualityFlags);

    if (format == OutputFormat.gif) {
      // Two-pass palette GIF for quality
      // Simplified single-pass here
      args.addAll(['-loop', '0']);
    } else if (format == OutputFormat.mp4) {
      args.addAll(['-c:v', 'libx264', '-c:a', 'aac', '-preset', 'fast']);
    } else if (format == OutputFormat.mkv) {
      args.addAll(['-c:v', 'libx264', '-c:a', 'aac', '-preset', 'fast']);
    } else if (format == OutputFormat.mov) {
      args.addAll(['-c:v', 'libx264', '-c:a', 'aac', '-preset', 'fast']);
    } else if (format == OutputFormat.avi) {
      args.addAll(['-c:v', 'mpeg4', '-c:a', 'mp3', '-q:v', '5']);
    } else if (format == OutputFormat.webm) {
      args.addAll(['-c:v', 'libvpx-vp9', '-c:a', 'libopus', '-b:v', '0']);
      if (quality != VideoQuality.original) {
        // Replace CRF with vp9 crf
        final crf = quality == VideoQuality.low
            ? '40'
            : quality == VideoQuality.medium
                ? '33'
                : '28';
        args.addAll(['-crf', crf]);
      }
    }

    args.add(outputPath);
    return args;
  }
}
