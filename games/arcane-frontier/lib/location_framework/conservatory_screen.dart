import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'conservatory_layers.dart';
import 'conservatory_renderer.dart';
import 'conservatory_tiles.dart';
import 'grid_location.dart';

class ConservatoryStudyScreen extends StatefulWidget {
  const ConservatoryStudyScreen({super.key});

  @override
  State<ConservatoryStudyScreen> createState() =>
      _ConservatoryStudyScreenState();
}

class _ConservatoryStudyScreenState extends State<ConservatoryStudyScreen> {
  late ConservatoryLayers _layers;
  late final Future<ConservatoryTileKit> _kit;
  late LocationFamily _family;
  late final int _seed;
  late ConservatoryView _view;
  late Cell _player;
  List<Cell> _route = [];
  String? _selected;
  bool _exportingAtlas = false;
  final TransformationController _camera = TransformationController();
  Size? _cameraSize;
  double _requestedZoom = 1;
  String _message = 'Explore the open floor or inspect a mounted workstation.';

  @override
  void initState() {
    super.initState();
    _family = LocationFamily.values.firstWhere(
      (family) => family.name == Uri.base.queryParameters['family'],
      orElse: () => LocationFamily.branching,
    );
    _seed = int.tryParse(Uri.base.queryParameters['seed'] ?? '') ?? 41;
    _layers = ConservatoryLayers.generate(family: _family, seed: _seed);
    _kit = ConservatoryTileKit.load();
    _player = _layers.location.entry;
    _requestedZoom = Uri.base.queryParameters['detail'] == '1' ? 2 : 1;
    _view = ConservatoryView.values.firstWhere(
      (view) => view.name == Uri.base.queryParameters['view'],
      orElse: () => ConservatoryView.finalView,
    );
  }

  @override
  void dispose() {
    _camera.dispose();
    _kit.then((kit) => kit.atlas.dispose()).ignore();
    super.dispose();
  }

  void _setCamera(double zoom) {
    _requestedZoom = zoom;
    final size = _cameraSize;
    if (size == null) return;
    final fixtures = _layers.workstations;
    final focus =
        fixtures.fold<Offset>(
          Offset.zero,
          (sum, fixture) =>
              sum + Offset(fixture.cell.x + .5, fixture.cell.y + .5),
        ) /
        fixtures.length.toDouble();
    final x =
        (size.width / 2 -
                focus.dx * size.width / _layers.location.columns * zoom)
            .clamp(size.width * (1 - zoom), 0.0)
            .toDouble();
    final y =
        (size.height / 2 -
                focus.dy * size.height / _layers.location.rows * zoom)
            .clamp(size.height * (1 - zoom), 0.0)
            .toDouble();
    _camera.value = Matrix4.identity()
      ..setEntry(0, 0, zoom)
      ..setEntry(1, 1, zoom)
      ..setEntry(0, 3, x)
      ..setEntry(1, 3, y);
  }

  void _navigate(Cell cell) {
    final location = _layers.location;
    if (!location.walk.contains(cell)) {
      setState(() {
        _message = 'Blocked cell $cell. Position $_player is unchanged.';
      });
      return;
    }
    final route = location.path(_player, cell);
    if (route.isEmpty) {
      setState(() => _message = 'No reachable route to $cell.');
      return;
    }
    setState(() {
      _route = route;
      _player = cell;
      _selected = null;
      _message =
          'Position $_player · followed ${route.length} reachable cells.';
    });
  }

  void _inspect(InstalledFixture fixture) {
    final route = _layers.location.path(_player, fixture.approach);
    if (route.isEmpty) {
      setState(() => _message = '${fixture.id}: approach is unreachable.');
      return;
    }
    setState(() {
      _route = route;
      _player = fixture.approach;
      _selected = fixture.id;
      _message =
          '${fixture.id}: reachable approach ${fixture.approach}; '
          'mounted at ${fixture.mount}. Route ${route.length} cells.';
    });
  }

  void _reset() => setState(() {
    _player = _layers.location.entry;
    _route = [];
    _selected = null;
    _message = 'Explore the open floor or inspect a mounted workstation.';
  });

  void _setFamily(LocationFamily family) {
    if (family == _family) return;
    setState(() {
      _family = family;
      _layers = ConservatoryLayers.generate(family: family, seed: _seed);
      _player = _layers.location.entry;
      _route = [];
      _selected = null;
      _requestedZoom = 1;
      _cameraSize = null;
      _camera.value = Matrix4.identity();
      _message =
          '${_familyLabel(family)} construction loaded from the shared cell kit.';
    });
  }

  String _familyLabel(LocationFamily family) => switch (family) {
    LocationFamily.branching => 'Branching',
    LocationFamily.loop => 'Courtyard loop',
    LocationFamily.spine => 'Gallery spine',
  };

  Future<void> _showRecord(ConservatoryTileKit kit) => _showExport(
    title: 'Generation record',
    label: jsonEncode({
      'grid': _layers.location.toJson(),
      'layers': _layers.toJson(),
      'atlasManifest': kit.manifest,
    }),
    message: 'Generation record ready',
  );

  Future<void> _showAtlasExport(ConservatoryTileKit kit) async {
    setState(() => _exportingAtlas = true);
    try {
      final bytes = await kit.pngBytes();
      if (!mounted) return;
      await _showExport(
        title: 'Reusable tile atlas',
        label: base64Encode(bytes),
        message: 'Tile atlas ready',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The tile atlas could not be exported.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingAtlas = false);
    }
  }

  Future<void> _showExport({
    required String title,
    required String label,
    required String message,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Semantics(
          label: label,
          excludeSemantics: true,
          child: Text(message),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData(
      useMaterial3: true,
      fontFamily: 'SourceSans3',
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff31594e),
        surface: const Color(0xfff3efdf),
      ),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    ),
    child: FutureBuilder<ConservatoryTileKit>(
      future: _kit,
      builder: (context, snapshot) {
        final kit = snapshot.data;
        return Scaffold(
          backgroundColor: const Color(0xffe7e8da),
          appBar: AppBar(
            toolbarHeight: 64,
            backgroundColor: const Color(0xfff3efdf),
            foregroundColor: const Color(0xff294b40),
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Buried Conservatory',
                  style: TextStyle(fontSize: 17),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${_familyLabel(_family)} · seed $_seed · shared kit',
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Inspect generation record',
                onPressed: kit == null ? null : () => _showRecord(kit),
                icon: const Icon(Icons.data_object, size: 22),
              ),
              IconButton(
                tooltip: 'Export tile atlas',
                onPressed: kit == null || _exportingAtlas
                    ? null
                    : () => _showAtlasExport(kit),
                icon: const Icon(Icons.grid_view, size: 22),
              ),
            ],
          ),
          body: kit == null
              ? Center(
                  child: snapshot.hasError
                      ? const Text('The conservatory tile kit could not load.')
                      : const CircularProgressIndicator(),
                )
              : SafeArea(
                  top: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth > constraints.maxHeight) {
                        return Row(
                          children: [
                            Expanded(child: _map(kit)),
                            SizedBox(
                              width: 290,
                              child: SingleChildScrollView(
                                child: Column(
                                  children: [_viewPicker(), _footer()],
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          _viewPicker(),
                          Expanded(child: _map(kit)),
                          _footer(),
                        ],
                      );
                    },
                  ),
                ),
        );
      },
    ),
  );

  Widget _viewPicker() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    child: Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<LocationFamily>(
            key: const ValueKey('conservatory-family-picker'),
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              textStyle: const TextStyle(fontSize: 12),
            ),
            segments: const [
              ButtonSegment(
                value: LocationFamily.branching,
                label: Text('Branch'),
              ),
              ButtonSegment(value: LocationFamily.loop, label: Text('Loop')),
              ButtonSegment(value: LocationFamily.spine, label: Text('Spine')),
            ],
            selected: {_family},
            onSelectionChanged: (selection) => _setFamily(selection.single),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<ConservatoryView>(
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            style: SegmentedButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              textStyle: const TextStyle(fontSize: 13),
            ),
            segments: const [
              ButtonSegment(
                value: ConservatoryView.structure,
                label: Text('Structure'),
              ),
              ButtonSegment(
                value: ConservatoryView.environment,
                label: Text('Environment'),
              ),
              ButtonSegment(
                value: ConservatoryView.finalView,
                label: Text('Final'),
              ),
            ],
            selected: _view == ConservatoryView.atlas ? {} : {_view},
            emptySelectionAllowed: true,
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) {
                setState(() => _view = selection.single);
              }
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => _setCamera(1),
              icon: const Icon(Icons.fit_screen, size: 18),
              label: const Text('Overview'),
            ),
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: () => _setCamera(2),
              icon: const Icon(Icons.zoom_in, size: 18),
              label: const Text('Detail'),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _map(ConservatoryTileKit kit) => LayoutBuilder(
    builder: (context, constraints) {
      final scene = _layers.location;
      final scale = math.min(
        constraints.maxWidth / scene.columns,
        constraints.maxHeight / scene.rows,
      );
      final width = scene.columns * scale;
      final height = scene.rows * scale;
      final size = Size(width, height);
      if (_cameraSize != size) {
        _cameraSize = size;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _cameraSize == size) _setCamera(_requestedZoom);
        });
      }
      final interactive = _view == ConservatoryView.finalView;
      return Center(
        child: SizedBox(
          width: width,
          height: height,
          child: Semantics(
            label: 'conservatory ${_family.name} ${_view.name} grid',
            container: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // A semantic tap supplies the map center, not a chosen cell.
              // Fixture buttons and the route control own accessible actions.
              excludeFromSemantics: true,
              onTapUp: interactive
                  ? (details) {
                      final point = _camera.toScene(details.localPosition);
                      _navigate(
                        Cell(
                          (point.dx / scale).floor(),
                          (point.dy / scale).floor(),
                        ),
                      );
                    }
                  : null,
              child: InteractiveViewer(
                transformationController: _camera,
                minScale: 1,
                maxScale: 2.5,
                onInteractionEnd: (_) {
                  _requestedZoom = _camera.value.getMaxScaleOnAxis();
                },
                child: ValueListenableBuilder<Matrix4>(
                  valueListenable: _camera,
                  builder: (context, transform, _) {
                    final targetSize = 48 / transform.getMaxScaleOnAxis();
                    return Stack(
                      children: [
                        CustomPaint(
                          size: size,
                          painter: ConservatoryPainter(
                            layers: _layers,
                            kit: kit,
                            view: _view,
                            player: _player,
                            route: _route,
                            selectedFixture: _selected,
                          ),
                        ),
                        if (interactive)
                          for (final fixture in _layers.workstations)
                            Positioned(
                              left:
                                  (fixture.cell.x + .5) * scale -
                                  targetSize / 2,
                              top:
                                  (fixture.cell.y + .5) * scale -
                                  targetSize / 2,
                              width: targetSize,
                              height: targetSize,
                              child: Semantics(
                                button: true,
                                label: 'Inspect ${fixture.id}',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _inspect(fixture),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _footer() => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
    decoration: const BoxDecoration(
      color: Color(0xfff3efdf),
      border: Border(top: BorderSide(color: Color(0xffcdd1bd))),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            switch (_view) {
              ConservatoryView.structure =>
                'Stonework, joined corners and framed passages.',
              ConservatoryView.environment =>
                'Connected roots, irrigation, planting and workstations.',
              ConservatoryView.finalView => _message,
              ConservatoryView.atlas => 'Reusable tiles · compatible endpoints',
            },
            key: const ValueKey('conservatory-status'),
            style: const TextStyle(fontSize: 13, height: 1.3),
          ),
        ),
        if (_view == ConservatoryView.finalView)
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => _navigate(_layers.location.exit),
                  child: const Text('Follow route to exit'),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(onPressed: _reset, child: const Text('Reset')),
            ],
          ),
      ],
    ),
  );
}
