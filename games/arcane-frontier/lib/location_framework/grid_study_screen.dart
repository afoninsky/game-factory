import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grid_location.dart';
import 'grid_renderer.dart';

class GridStudyScreen extends StatefulWidget {
  const GridStudyScreen({super.key});
  @override
  State<GridStudyScreen> createState() => _GridStudyScreenState();
}

class _GridStudyScreenState extends State<GridStudyScreen> {
  late GridLocation _location;
  late LocationFamily _family;
  late FrameworkView _view;
  late int _seed;
  late Cell _player;
  List<Cell> _route = [];
  String? _selected;
  String _message =
      'Tap open floor to test navigation, or inspect a mounted control.';

  @override
  void initState() {
    super.initState();
    final query = Uri.base.queryParameters;
    _family = LocationFamily.values.firstWhere(
      (f) => f.name == query['family'],
      orElse: () => LocationFamily.branching,
    );
    _view = FrameworkView.values.firstWhere(
      (v) => v.name == query['view'],
      orElse: () => FrameworkView.finalView,
    );
    _seed = int.tryParse(query['seed'] ?? '') ?? 41;
    _generate();
  }

  void _generate() {
    _location = GridLocation.generate(family: _family, seed: _seed);
    _player = _location.entry;
    _route = [];
    _selected = null;
  }

  void _navigate(Cell cell) {
    setState(() {
      if (!_location.walk.contains(cell)) {
        _message = 'Blocked cell $cell. Position $_player is unchanged.';
        return;
      }
      final route = _location.path(_player, cell);
      if (route.isEmpty) {
        _message = 'Rejected: no reachable route to $cell.';
        return;
      }
      _route = route;
      _player = cell;
      _message =
          'Position $_player · followed ${route.length} reachable cells.';
      _selected = null;
    });
  }

  void _inspect(InstalledFixture fixture) {
    final path = _location.path(_player, fixture.approach);
    setState(() {
      _route = path;
      _player = fixture.approach;
      _selected = fixture.id;
      _message =
          '${fixture.id}: reachable approach ${fixture.approach}; '
          'mounted at ${fixture.mount} on ${fixture.systemId}. Route ${path.length} cells.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final scene = _location;
    return Scaffold(
      backgroundColor: const Color(0xffedf0e8),
      appBar: AppBar(
        title: const Text('Neutral location kit'),
        backgroundColor: const Color(0xff294b53),
        foregroundColor: const Color(0xfff5f2e6),
        actions: [
          IconButton(
            tooltip: 'Inspect grid data',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Generation record'),
                content: SizedBox(
                  width: 600,
                  child: SingleChildScrollView(
                    child: SelectionArea(
                      child: Text(
                        const JsonEncoder.withIndent('  ')
                            .convert(scene.toJson()),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.data_object),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > constraints.maxHeight;
            if (wide) {
              return Row(
                children: [
                  Expanded(child: _map(scene)),
                  SizedBox(
                    width: 320,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [..._controls(scene), _legend(scene)],
                      ),
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                ..._controls(scene),
                Expanded(child: _map(scene)),
                _legend(scene),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _controls(GridLocation scene) => [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: SegmentedButton<LocationFamily>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: LocationFamily.branching,
                  label: Text('Branching'),
                ),
                ButtonSegment(value: LocationFamily.loop, label: Text('Loop')),
                ButtonSegment(
                  value: LocationFamily.spine,
                  label: Text('Spine'),
                ),
              ],
              selected: {_family},
              onSelectionChanged: (selection) => setState(() {
                _family = selection.single;
                _generate();
              }),
            ),
          ),
        ],
      ),
    ),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<FrameworkView>(
              key: ValueKey(_view),
              initialValue: _view,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Review layer',
                isDense: true,
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              items: [
                for (final v in FrameworkView.values)
                  DropdownMenuItem(value: v, child: Text(v.label)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _view = v);
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'New seed',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {
              _seed++;
              _generate();
            }),
          ),
        ],
      ),
    ),
    Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        'Seed $_seed · ${scene.graph.nodes.length} modules · ${scene.graph.cycleRank} loops · '
        '${scene.floodFill().length}/${scene.walk.length} walk cells',
        key: const ValueKey('grid-status'),
        style: const TextStyle(fontSize: 12),
      ),
    ),
  ];

  Widget _map(GridLocation scene) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / scene.columns,
          constraints.maxHeight / scene.rows,
        );
        final width = scale * scene.columns, height = scale * scene.rows;
        final interactive = _view == FrameworkView.finalView;
        return Center(
          child: SizedBox(
            width: width,
            height: height,
            child: Semantics(
              label: '${_family.name} ${_view.name} grid',
              container: true,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: interactive
                        ? (details) => _navigate(
                            Cell(
                              (details.localPosition.dx / scale).floor(),
                              (details.localPosition.dy / scale).floor(),
                            ),
                          )
                        : null,
                    child: CustomPaint(
                      size: Size(width, height),
                      painter: GridLocationPainter(
                        location: scene,
                        view: _view,
                        player: _player,
                        route: _route,
                        selectedFixture: _selected,
                      ),
                    ),
                  ),
                  if (interactive)
                    for (final fixture in scene.fixtures)
                      Positioned(
                        left: (fixture.cell.x + .5) * scale - 24,
                        top: (fixture.cell.y + .5) * scale - 24,
                        width: 48,
                        height: 48,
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
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _legend(GridLocation scene) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
    color: const Color(0xffe4e9df),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(switch (_view) {
          FrameworkView.topology =>
            'Graph first: nodes are modules; edges are planned connections.',
          FrameworkView.sockets => 'Matched ports are three cells wide. Module boundaries are outlined.',
          FrameworkView.walkability => 'Green: flood reached. Blue: reserved circulation. Rings: approaches.',
          FrameworkView.collision =>
            'Red: occupied. Stone and void are blocked. Blue: reserved route.',
          FrameworkView.structure =>
            'Floor, wall and door pieces only. Every piece is cell-sized.',
          FrameworkView.environment => 'Connected pipes, roots, mounted controls and constrained obstacles.',
          FrameworkView.kit =>
            'Sixteen endpoint masks. Cosmetic variants preserve every seam.',
          FrameworkView.finalView => _message,
        }, style: const TextStyle(fontSize: 13, height: 1.3)),
        if (_view == FrameworkView.finalView)
          SizedBox(
            height: 48,
            child: Row(
              children: [
                TextButton(
                  onPressed: () => _navigate(scene.exit),
                  child: const Text('Follow route to exit'),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _player = scene.entry;
                    _route = [];
                    _selected = null;
                  }),
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
