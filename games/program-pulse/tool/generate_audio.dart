import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _sampleRate = 22050;
const _secondsPerMusicBeat = .5; // 120 BPM: every Arcade window is beat-aligned.

void main() {
  final output = Directory('android/app/src/main/res/raw')
    ..createSync(recursive: true);
  _writeMusicBase(output);
  _writeMusicPercussion(output);
  _writeTone(output, 'kitchen_ui', .08, 520, 690, .32);
  _writeTone(output, 'kitchen_prep', .055, 880, 1040, .25);
  _writeTone(output, 'kitchen_rotate', .10, 420, 730, .38);
  _writeChord(output, 'kitchen_bell', <double>[1046.50, 1318.51], .22);
  _writeMovement(output);
  _writeChord(output, 'kitchen_delivery', <double>[523.25, 659.25], .30);
  _writeChord(output, 'kitchen_failure', <double>[246.94, 174.61], .38);
  _writeChord(output, 'kitchen_success', <double>[
    523.25,
    659.25,
    783.99,
    1046.50,
  ], .62);
}

void _writeMusicBase(Directory output) {
  const duration = 8.0;
  const bass = <double>[130.81, 146.83, 164.81, 146.83];
  const melody = <double>[
    523.25,
    659.25,
    587.33,
    783.99,
    659.25,
    587.33,
    523.25,
    493.88,
  ];
  final count = (_sampleRate * duration).round();
  final samples = List<double>.generate(count, (index) {
    final time = index / _sampleRate;
    final beatIndex = (time / _secondsPerMusicBeat).floor();
    final beatTime = time % _secondsPerMusicBeat;
    final attack = math.min(1.0, beatTime / .012);
    final pluck = attack * math.exp(-beatTime * 10.5);
    final bassFrequency = bass[(beatIndex ~/ 4) % bass.length];
    final melodyFrequency = melody[beatIndex % melody.length];
    final bassVoice =
        math.sin(2 * math.pi * bassFrequency * time) * .18 * pluck;
    final mallet =
        (math.sin(2 * math.pi * melodyFrequency * time) +
            .32 * math.sin(4 * math.pi * melodyFrequency * time)) *
        .16 *
        pluck;
    final backbeatTime = (time + .25) % _secondsPerMusicBeat;
    final backbeatEnvelope =
        math.min(1.0, backbeatTime / .008) * math.exp(-backbeatTime * 18);
    final glass =
        math.sin(2 * math.pi * melodyFrequency * 2 * time) *
        .055 *
        backbeatEnvelope;
    return _softLimit(bassVoice + mallet + glass);
  });
  _writeWav(File('${output.path}/kitchen_music_base.wav'), samples);
}

void _writeMusicPercussion(Directory output) {
  const duration = 8.0;
  final count = (_sampleRate * duration).round();
  final samples = List<double>.generate(count, (index) {
    final time = index / _sampleRate;
    final beatTime = time % _secondsPerMusicBeat;
    final kickEnvelope = math.exp(-beatTime * 25);
    final kickFrequency = 76 - 35 * math.min(1, beatTime / .12);
    final kick =
        math.sin(2 * math.pi * kickFrequency * beatTime) * kickEnvelope * .30;
    final shakerTime = (time + .25) % _secondsPerMusicBeat;
    final shakerEnvelope = math.exp(-shakerTime * 45);
    final hash = ((index * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff;
    final shaker = (hash * 2 - 1) * shakerEnvelope * .15;
    final barAccent = (time % 2.0) < .055
        ? math.sin(2 * math.pi * 1180 * time) *
              math.exp(-(time % 2.0) * 55) *
              .10
        : 0.0;
    return _softLimit(kick + shaker + barAccent);
  });
  _writeWav(File('${output.path}/kitchen_music_percussion.wav'), samples);
}

void _writeTone(
  Directory output,
  String name,
  double duration,
  double startFrequency,
  double endFrequency,
  double gain,
) {
  final count = (_sampleRate * duration).round();
  var phase = 0.0;
  final samples = List<double>.generate(count, (index) {
    final progress = index / math.max(1, count - 1);
    final frequency =
        startFrequency + (endFrequency - startFrequency) * progress;
    phase += 2 * math.pi * frequency / _sampleRate;
    final envelope = math.sin(math.pi * progress) * (1 - progress * .45);
    return math.sin(phase) * envelope * gain;
  });
  _writeWav(File('${output.path}/$name.wav'), samples);
}

void _writeMovement(Directory output) {
  const duration = .22;
  final count = (_sampleRate * duration).round();
  final samples = List<double>.generate(count, (index) {
    final time = index / _sampleRate;
    final progress = index / math.max(1, count - 1);
    final envelope = math.sin(math.pi * progress) * .28;
    final roller = math.sin(2 * math.pi * (95 + progress * 80) * time);
    final click = math.sin(2 * math.pi * 760 * time) * math.exp(-time * 35);
    return _softLimit((roller + click * .45) * envelope);
  });
  _writeWav(File('${output.path}/kitchen_move.wav'), samples);
}

void _writeChord(
  Directory output,
  String name,
  List<double> frequencies,
  double duration,
) {
  final count = (_sampleRate * duration).round();
  final samples = List<double>.generate(count, (index) {
    final time = index / _sampleRate;
    final progress = index / math.max(1, count - 1);
    var value = 0.0;
    for (var note = 0; note < frequencies.length; note += 1) {
      final start = note * .065;
      if (time < start) continue;
      final noteTime = time - start;
      final attack = math.min(1.0, noteTime / .012);
      final envelope =
          attack * math.exp(-noteTime * 4.8) * (1 - progress * .35);
      value += math.sin(2 * math.pi * frequencies[note] * noteTime) * envelope;
    }
    return _softLimit(value / math.max(1, frequencies.length) * .68);
  });
  _writeWav(File('${output.path}/$name.wav'), samples);
}

double _softLimit(double value) => value / (1 + value.abs());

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
