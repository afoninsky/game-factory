import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _sampleRate = 22050;

void main() {
  final output = Directory('android/app/src/main/res/raw')
    ..createSync(recursive: true);
  _writeTone(output, 'route_rotate', 0.07, (time) => 620 + 300 * time);
  _writeTone(output, 'route_placed', 0.11, (time) => 360 + 180 * time);
  _writeTone(output, 'route_rejected', 0.14, (time) => 210 - 75 * time);
  _writeTone(output, 'route_undo', 0.09, (time) => 380 - 130 * time);
  _writeSolved(output);
}

void _writeTone(
  Directory output,
  String name,
  double duration,
  double Function(double progress) frequency,
) {
  final samples = <double>[];
  var phase = 0.0;
  final count = (_sampleRate * duration).round();
  for (var index = 0; index < count; index += 1) {
    final progress = index / math.max(1, count - 1);
    phase += 2 * math.pi * frequency(progress) / _sampleRate;
    final envelope = math.sin(math.pi * progress) * (1 - progress * 0.55);
    samples.add(math.sin(phase) * envelope * 0.42);
  }
  _writeWav(File('${output.path}/$name.wav'), samples);
}

void _writeSolved(Directory output) {
  final samples = <double>[];
  const frequencies = <double>[523.25, 659.25, 783.99];
  const duration = 0.48;
  final count = (_sampleRate * duration).round();
  for (var index = 0; index < count; index += 1) {
    final time = index / _sampleRate;
    final progress = index / math.max(1, count - 1);
    var value = 0.0;
    for (var note = 0; note < frequencies.length; note += 1) {
      final start = note * 0.075;
      if (time >= start) {
        final noteProgress = math.min(1.0, (time - start) / 0.32);
        final envelope =
            math.sin(math.pi * noteProgress) * (1 - progress * 0.4);
        value +=
            math.sin(2 * math.pi * frequencies[note] * (time - start)) *
            envelope;
      }
    }
    samples.add(value / frequencies.length * 0.62);
  }
  _writeWav(File('${output.path}/route_solved.wav'), samples);
}

void _writeWav(File file, List<double> samples) {
  const channels = 1;
  const bitsPerSample = 16;
  final dataLength = samples.length * 2;
  final bytes = BytesBuilder(copy: false);

  void ascii(String value) => bytes.add(value.codeUnits);
  void uint16(int value) {
    final data = ByteData(2)..setUint16(0, value, Endian.little);
    bytes.add(data.buffer.asUint8List());
  }

  void uint32(int value) {
    final data = ByteData(4)..setUint32(0, value, Endian.little);
    bytes.add(data.buffer.asUint8List());
  }

  ascii('RIFF');
  uint32(36 + dataLength);
  ascii('WAVEfmt ');
  uint32(16);
  uint16(1);
  uint16(channels);
  uint32(_sampleRate);
  uint32(_sampleRate * channels * bitsPerSample ~/ 8);
  uint16(channels * bitsPerSample ~/ 8);
  uint16(bitsPerSample);
  ascii('data');
  uint32(dataLength);
  for (final sample in samples) {
    final value = (sample.clamp(-1.0, 1.0) * 32767).round();
    final data = ByteData(2)..setInt16(0, value, Endian.little);
    bytes.add(data.buffer.asUint8List());
  }
  file.writeAsBytesSync(bytes.takeBytes(), flush: true);
}
