import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _sampleRate = 22050;
const _secondsPerMusicBeat =
    .5; // 120 BPM: every Arcade window is beat-aligned.

void main(List<String> arguments) {
  final output = Directory(
    arguments.where((value) => value != '--music-only').firstOrNull ??
        'android/app/src/main/res/raw',
  )..createSync(recursive: true);
  _writeMusicBase(output);
  _writeMusicPercussion(output);
  if (arguments.contains('--music-only')) return;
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

// Eight bars, mono 16-bit PCM: 705,600 decoded bytes per stem, within
// Android SoundPool's short-sample budget. Both stems share the same loop.
const _musicDuration = 16.0;

void _writeMusicBase(Directory output) {
  final samples = List<double>.filled(
    (_sampleRate * _musicDuration).round(),
    0,
  );
  const chords = <List<int>>[
    [48, 55, 59, 64], // Cmaj7
    [45, 52, 55, 60], // Am7
    [41, 48, 52, 57], // Fmaj7
    [43, 50, 55, 59], // G
  ];
  const melody = <int?>[
    64,
    null,
    67,
    64,
    62,
    null,
    60,
    null,
    60,
    64,
    null,
    65,
    62,
    null,
    59,
    62,
  ];
  for (var bar = 0; bar < 8; bar += 1) {
    final chord = chords[bar % chords.length];
    final start = bar * 4 * _secondsPerMusicBeat;
    for (var voice = 0; voice < chord.length; voice += 1) {
      _addMusicNote(samples, start + voice * .035, 2.1, chord[voice], .048);
    }
    _addMusicNote(samples, start, .9, chord.first - 12, .075);
    _addMusicNote(samples, start + 1.0, .8, chord.first - 12, .045);
  }
  for (var index = 0; index < melody.length; index += 1) {
    if (melody[index] case final note?) {
      _addMusicNote(samples, index + .25, .85, note, .070);
    }
  }
  _writeWav(
    File('${output.path}/kitchen_music_base.wav'),
    samples.map(_softLimit).toList(growable: false),
  );
}

void _addMusicNote(
  List<double> samples,
  double start,
  double duration,
  int midi,
  double gain,
) {
  final frequency = 440 * math.pow(2, (midi - 69) / 12);
  final startSample = (start * _sampleRate).round();
  final count = (duration * _sampleRate).round();
  for (var index = 0; index < count; index += 1) {
    final time = index / _sampleRate;
    final attack = math.min(1.0, time / .035);
    final release = math.min(1.0, (count - 1 - index) / (_sampleRate * .22));
    final envelope = attack * attack * release * math.exp(-time * 2.4);
    final phase = 2 * math.pi * frequency * time;
    final voice =
        math.sin(phase) + .12 * math.sin(phase * 2) * math.exp(-time * 6);
    // Wrap note tails into the opening: no chopped chord at the loop seam.
    samples[(startSample + index) % samples.length] += voice * envelope * gain;
  }
}

void _writeMusicPercussion(Directory output) {
  final count = (_sampleRate * _musicDuration).round();
  var noiseState = 731;
  var filteredNoise = 0.0;
  final samples = List<double>.generate(count, (index) {
    final time = index / _sampleRate;
    final beatTime = time % (2 * _secondsPerMusicBeat);
    final attack = math.min(1.0, beatTime / .012);
    final kick =
        math.sin(2 * math.pi * 58 * beatTime) *
        attack *
        math.exp(-beatTime * 20) *
        .18;
    noiseState = (noiseState * 1664525 + 1013904223) & 0xffffffff;
    final noise = (noiseState / 0xffffffff) * 2 - 1;
    filteredNoise += .12 * (noise - filteredNoise);
    final brushTime = (time + .5) % 1.0;
    final brushEnvelope =
        math.min(1.0, brushTime / .02) * math.exp(-brushTime * 18);
    // Soft brushed texture; no sharp hi-hat or high-pitched bar accent.
    final edgeFade = math.min(1.0, math.min(time, _musicDuration - time) / .02);
    return _softLimit(kick + filteredNoise * brushEnvelope * .14) * edgeFade;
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
