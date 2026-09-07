import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../platform/dispatch_platform.dart';
import 'dispatch_rules.dart';

class DispatchSession extends ChangeNotifier {
  DispatchSession({DispatchPlatform? platform, DispatchGenerator? generator})
    : platform = platform ?? DispatchPlatform(),
      generator = generator ?? const DispatchGenerator() {
    puzzle = this.generator.forShift(0);
  }

  final DispatchPlatform platform;
  final DispatchGenerator generator;
  late DispatchPuzzle puzzle;
  DispatchState state = const DispatchState();
  final List<DispatchState> _history = [];
  final List<int> _actions = [];
  int shift = 0;
  int completed = 0;
  int undos = 0;
  bool sound = true;
  bool music = true;
  bool welcomed = false;
  bool onboardingDone = false;
  int lastDeliveryCount = 0;
  int? get tutorialParcel {
    if (onboardingDone || shift != 0 || status != DispatchStatus.playing) {
      return null;
    }
    if (_actions.isEmpty) return 0;
    if (_actions.length == 1 && _actions.first == 0) return 1;
    if (_actions.length == 2 && _actions[0] == 0 && _actions[1] == 1) return 4;
    return null;
  }

  int get tutorialStep => tutorialParcel == 0
      ? 0
      : tutorialParcel == 1
      ? 1
      : 2;
  bool haptics = true;
  bool ready = false;
  bool active = true;
  bool disposed = false;
  String? storageNotice;
  String message = 'Tap a suitcase whose arrow lane is clear.';
  int revision = 0;
  int? lastParcel;
  String lastEvent = 'start';
  Future<void> _writes = Future.value();

  DispatchStatus get status => state.status(puzzle);
  bool get canUndo => _history.isNotEmpty;
  List<int> get actions => List.unmodifiable(_actions);
  String get shiftLabel => shift == 0
      ? 'FIRST SHIFT'
      : 'SHIFT ${(shift + 1).toString().padLeft(2, '0')}';

  Future<void> load() async {
    try {
      final value = await platform.read().timeout(const Duration(seconds: 3));
      if (value != null) {
        _restore(value);
      }
    } catch (_) {
      storageNotice = 'Save unavailable. You can still play this session.';
    }
    ready = true;
    _configureAudio();
    if (!disposed) {
      notifyListeners();
    }
  }

  void _restore(String value) {
    try {
      final data = jsonDecode(value) as Map<String, dynamic>;
      final savedShift = data['shift'] as int;
      final savedCompleted = data['completed'] as int;
      final savedUndos = data['undos'] as int;
      final savedActions = (data['actions'] as List<dynamic>).cast<int>();
      final savedSound = data['sound'] as bool;
      final savedHaptics = data['haptics'] as bool;
      if (data['version'] != 1 ||
          data['generator'] != DispatchGenerator.version ||
          savedShift < 0 ||
          savedShift > 1000000 ||
          savedCompleted < 0 ||
          savedCompleted > savedShift + 1 ||
          savedCompleted < savedShift ||
          savedUndos < 0 ||
          savedActions.length > 20) {
        throw const FormatException('Unsupported save');
      }
      final savedPuzzle = generator.forShift(savedShift);
      var restored = const DispatchState();
      final history = <DispatchState>[];
      for (final id in savedActions) {
        final after = restored.remove(savedPuzzle, id);
        if (after == null) {
          throw const FormatException('Invalid move history');
        }
        history.add(restored);
        restored = after;
      }
      if (restored.status(savedPuzzle) == DispatchStatus.cleared &&
          savedCompleted != savedShift + 1) {
        throw const FormatException('Inconsistent completion');
      }
      puzzle = savedPuzzle;
      state = restored;
      shift = savedShift;
      completed = savedCompleted;
      undos = savedUndos;
      sound = savedSound;
      haptics = savedHaptics;
      music = data['music'] is bool ? data['music'] as bool : true;
      welcomed = data['welcomed'] is bool ? data['welcomed'] as bool : true;
      onboardingDone = data['onboardingDone'] is bool
          ? data['onboardingDone'] as bool
          : true;
      _actions.addAll(savedActions);
      _history.addAll(history);
      message = status == DispatchStatus.playing
          ? 'Welcome back. Your dispatch is right where you left it.'
          : _resultMessage();
    } catch (_) {
      storageNotice =
          'The previous save could not be read. Starting a fresh shift.';
    }
  }

  String encode() => jsonEncode(<String, Object>{
    'version': 1,
    'generator': DispatchGenerator.version,
    'shift': shift,
    'completed': completed,
    'undos': undos,
    'actions': _actions,
    'sound': sound,
    'music': music,
    'welcomed': welcomed,
    'onboardingDone': onboardingDone,
    'haptics': haptics,
  });

  Future<void> persist() {
    final value = encode();
    // Serialize snapshots, including fast undo/next, so a slow earlier write
    // cannot replace newer progress during lifecycle changes.
    _writes = _writes.then((_) async {
      try {
        await platform.write(value);
        if (storageNotice != null) {
          storageNotice = null;
          if (!disposed) {
            notifyListeners();
          }
        }
      } catch (_) {
        storageNotice = 'Progress could not be saved. Keep this session open.';
        if (!disposed) {
          notifyListeners();
        }
      }
    });
    return _writes;
  }

  void remove(int id) {
    if (!ready || !active || status != DispatchStatus.playing) {
      return;
    }
    if (id < 0 ||
        id >= puzzle.parcels.length ||
        state.removed & (1 << id) != 0) {
      return;
    }
    final after = state.remove(puzzle, id);
    if (after == null) {
      final p = puzzle.parcels[id];
      message =
          'Suitcase ${p.destination.label} is blocked ${p.direction.name}. Clear its lane first.';
      _changed('blocked', id, save: false);
      return;
    }
    _history.add(state);
    _actions.add(id);
    final deliveredNow = after.delivered - state.delivered;
    lastDeliveryCount = deliveredNow;
    if (_actions.length >= 3 || (_actions.isNotEmpty && _actions.first != 0)) {
      onboardingDone = true;
    }
    state = after;
    if (status == DispatchStatus.cleared) {
      if (completed <= shift) {
        completed = shift + 1;
      }
      message = _resultMessage();
      _changed('clear', id);
    } else if (status == DispatchStatus.jammed) {
      message = _resultMessage();
      _changed('jam', id);
    } else if (deliveredNow > 0) {
      message = deliveredNow > 1
          ? '$deliveredNow suitcases dispatched in a cascade!'
          : 'Delivered. Next up: ${puzzle.orders[state.delivered].label}.';
      _changed(deliveredNow > 1 ? 'cascade' : 'deliver', id);
    } else {
      message =
          'Held for later. ${3 - state.tray.length} ${3 - state.tray.length == 1 ? 'slot' : 'slots'} left.';
      _changed('hold', id);
    }
  }

  String _resultMessage() => status == DispatchStatus.cleared
      ? 'Every suitcase made the flight. Ready for another shift.'
      : 'Three waiting suitcases. Undo and make room for ${puzzle.orders[state.delivered].label}.';

  void undo() {
    if (!ready || !active || !canUndo) {
      return;
    }
    state = _history.removeLast();
    _actions.removeLast();
    undos++;
    message = 'One step back. Try a different suitcase.';
    _changed('undo', null);
  }

  void restart() {
    if (!ready || !active) {
      return;
    }
    state = const DispatchState();
    _history.clear();
    _actions.clear();
    undos = 0;
    message = 'Fresh belt. Same suitcases, same flight order.';
    _changed('undo', null);
  }

  void next() {
    if (!ready ||
        !active ||
        status != DispatchStatus.cleared ||
        shift >= 1000000) {
      return;
    }
    shift++;
    puzzle = generator.forShift(shift);
    state = const DispatchState();
    _history.clear();
    _actions.clear();
    undos = 0;
    message = 'Watch the order. Keep a holding slot free.';
    _changed('start', null);
  }

  void startPlaying() {
    welcomed = true;
    _configureAudio();
    _changed('start', null);
  }

  void skipTutorial() {
    onboardingDone = true;
    _changed('setting', null);
  }

  void setMusic(bool value) {
    music = value;
    _changed('setting', null);
  }

  void _configureAudio() {
    unawaited(
      platform
          .configureAudio(
            sound: sound,
            music: music,
            active: active && welcomed,
          )
          .catchError((Object _) {}),
    );
  }

  void setSound(bool value) {
    sound = value;
    _changed('setting', null);
  }

  void setHaptics(bool value) {
    haptics = value;
    _changed('setting', null);
  }

  void setActive(bool value) {
    active = value;
    _configureAudio();
    if (!value && ready) {
      unawaited(persist());
    }
  }

  void _changed(String event, int? parcel, {bool save = true}) {
    lastEvent = event;
    lastParcel = parcel;
    revision++;
    if (event == 'setting') _configureAudio();
    if (active && event != 'setting') {
      unawaited(
        platform
            .feedback(event, sound: sound, haptics: haptics)
            .catchError((Object _) {}),
      );
    }
    notifyListeners();
    if (save) {
      unawaited(persist());
    }
  }

  @override
  void dispose() {
    disposed = true;
    unawaited(
      platform
          .configureAudio(sound: false, music: false, active: false)
          .catchError((Object _) {}),
    );
    super.dispose();
  }
}
