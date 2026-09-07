import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'location_renderer.dart';
import 'location_scene.dart';

/// Isolated asset review surface. It never loads or advances a saved game.
class ArtStudyScreen extends StatefulWidget {
  const ArtStudyScreen({super.key});

  @override
  State<ArtStudyScreen> createState() => _ArtStudyScreenState();
}

class _ArtStudyScreenState extends State<ArtStudyScreen> {
  late StudyBiome _biome;
  late int _seed;
  late StudyScene _scene;
  StudyArt? _art;
  String? _error;
  String? _selected;
  bool _terrain = false;
  bool _environment = false;
  bool _grayscale = false;

  @override
  void initState() {
    super.initState();
    final query = Uri.base.queryParameters;
    _biome = StudyBiome.values.firstWhere(
      (value) => value.name == query['biome'],
      orElse: () => StudyBiome.buriedConservatory,
    );
    _seed = int.tryParse(query['seed'] ?? '') ?? 41;
    _terrain = query['terrain'] == '1';
    _environment = _indoors && !_terrain && query['environment'] == '1';
    _grayscale = query['gray'] == '1';
    _scene = StudyScene.generate(_biome, _seed);
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final art = await StudyArt.load();
      if (!mounted) {
        art.dispose();
        return;
      }
      setState(() => _art = art);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The asset kit could not be loaded.');
      }
    }
  }

  @override
  void dispose() {
    _art?.dispose();
    super.dispose();
  }

  void _change({StudyBiome? biome, bool next = false}) {
    setState(() {
      _biome = biome ?? _biome;
      if (!_indoors) _environment = false;
      if (next) _seed++;
      _scene = StudyScene.generate(_biome, _seed);
      _selected = null;
    });
  }

  String _name(StudyBiome biome) => switch (biome) {
    StudyBiome.glasshouse => 'Glasshouse',
    StudyBiome.reedArchive => 'Reed archive',
    StudyBiome.kilnOrchard => 'Kiln orchard',
    StudyBiome.buriedConservatory => 'Conservatory',
    StudyBiome.floodedArchiveVault => 'Archive vault',
    StudyBiome.breachedServiceHall => 'Service hall',
  };

  bool get _indoors => _biome.index >= StudyBiome.buriedConservatory.index;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xffedf0df),
    appBar: AppBar(
      backgroundColor: const Color(0xff254939),
      foregroundColor: const Color(0xfffff3d8),
      title: Text(_indoors ? 'The hidden frontier' : 'The living frontier'),
      actions: [
        IconButton(
          tooltip: 'About this art study',
          icon: const Icon(Icons.info_outline),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('An asset composition study'),
              content: const Text(
                'Compare hidden interiors and open ruins. Change the layout, '
                'inspect the objects, or hide the scenery to examine the '
                'terrain and structure. These are proposed biome variants; '
                'inspection does not operate devices or advance a saved game.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  FilledButton(onPressed: _load, child: const Text('Retry')),
                ],
              ),
            )
          : _art == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 720 &&
                    constraints.maxWidth > constraints.maxHeight) {
                  return Row(
                    children: [
                      Expanded(child: _world()),
                      SizedBox(
                        width: 300,
                        child: SingleChildScrollView(child: _controls()),
                      ),
                    ],
                  );
                }
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      _biomes(),
                      AspectRatio(aspectRatio: 3 / 4, child: _world()),
                      _controls(showBiomes: false),
                    ],
                  ),
                );
              },
            ),
    ),
  );

  Widget _biomes() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: Column(
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Interiors'),
              selected: _indoors,
              onSelected: (_) => _change(biome: StudyBiome.buriedConservatory),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.standard,
            ),
            ChoiceChip(
              label: const Text('Outdoors'),
              selected: !_indoors,
              onSelected: (_) => _change(biome: StudyBiome.glasshouse),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              visualDensity: VisualDensity.standard,
            ),
          ],
        ),
        Wrap(
          spacing: 4,
          alignment: WrapAlignment.center,
          children: StudyBiome.values
              .where(
                (biome) =>
                    (biome.index >= StudyBiome.buriedConservatory.index) ==
                    _indoors,
              )
              .map(
                (biome) => ChoiceChip(
                  label: Text(
                    biome == StudyBiome.floodedArchiveVault
                        ? 'Archive'
                        : _name(biome),
                  ),
                  showCheckmark: false,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                  labelStyle: TextStyle(
                    fontSize: 14,
                    fontWeight: _biome == biome
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                  selected: _biome == biome,
                  onSelected: (_) => _change(biome: biome),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard,
                ),
              )
              .toList(),
        ),
      ],
    ),
  );

  Widget _world() => LayoutBuilder(
    builder: (context, constraints) {
      final scale = math.min(
        constraints.maxWidth / _scene.size.width,
        constraints.maxHeight / _scene.size.height,
      );
      final size = Size(_scene.size.width * scale, _scene.size.height * scale);
      return Semantics(
        label: '${_name(_biome)} landscape',
        container: true,
        explicitChildNodes: true,
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: ClipRect(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: const ValueKey('location-canvas'),
                        painter: StudyLocationPainter(
                          scene: _scene,
                          art: _art!,
                          selectedId: _selected,
                          terrainOnly: _terrain,
                          environmentOnly: _environment,
                          grayscale: _grayscale,
                        ),
                      ),
                    ),
                  ),
                  if (!_terrain && !_environment)
                    for (final object in _scene.interactables)
                      _worldTarget(object, scale, size),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _worldTarget(StudyPlacement object, double scale, Size size) {
    final width = math.max(48.0, object.interactionBounds.width * scale);
    final height = math.max(48.0, object.interactionBounds.height * scale);
    final center = object.interactionBounds.center * scale;
    return Positioned(
      left: (center.dx - width / 2).clamp(0.0, math.max(0, size.width - width)),
      top: (center.dy - height / 2).clamp(
        0.0,
        math.max(0, size.height - height),
      ),
      width: width,
      height: height,
      child: Semantics(
        label: 'Inspect ${object.label}',
        button: true,
        selected: _selected == object.id,
        child: Tooltip(
          message: object.label,
          excludeFromSemantics: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: ValueKey('inspect-${object.id}'),
              onTap: () => setState(() => _selected = object.id),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controls({bool showBiomes = true}) {
    final selected = _scene.interactables
        .where((object) => object.id == _selected)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showBiomes) _biomes(),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Layout $_seed · same asset kit',
                  style: const TextStyle(color: Color(0xff36543e)),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _change(next: true),
                icon: const Icon(Icons.refresh),
                label: const Text('New layout'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: Text(_indoors ? 'Structure only' : 'Terrain only'),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
                selected: _terrain,
                onSelected: (value) => setState(() {
                  _terrain = value;
                  if (value) _environment = false;
                }),
              ),
              if (_indoors)
                FilterChip(
                  label: const Text('Environment only'),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard,
                  selected: _environment,
                  onSelected: (value) => setState(() {
                    _environment = value;
                    if (value) _terrain = false;
                  }),
                ),
              FilterChip(
                label: const Text('Grayscale'),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.standard,
                selected: _grayscale,
                onSelected: (value) => setState(() => _grayscale = value),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xfffffae9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xff9aa780)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selected?.label ?? 'Inspect the frontier',
                  style: const TextStyle(
                    fontFamily: 'Alegreya',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff244633),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  selected?.detail ?? 'Tap a marked object in the landscape or choose one below.',
                  style: const TextStyle(color: Color(0xff354636)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final object in _scene.interactables)
                ActionChip(
                  avatar: const Icon(Icons.search, size: 18),
                  label: Text(object.label),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  visualDensity: VisualDensity.standard,
                  onPressed: () => setState(() {
                    _selected = object.id;
                    _terrain = false;
                    _environment = false;
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
