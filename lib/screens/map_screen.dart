import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/campus_map_data.dart';
import '../models/campus_place.dart';
import '../models/map_pin.dart';
import '../services/pin_service.dart';
import '../theme/app_theme.dart';
import '../utils/map_search.dart';
import '../utils/pin_filters.dart';
import '../widgets/app_shell.dart';
import '../widgets/common/common.dart';
import '../widgets/map/add_pin_sheet.dart';
import '../widgets/map/building_sheet.dart';
import '../widgets/map/campus_map_painter.dart';
import '../widgets/map/pin_detail_sheet.dart';
import '../widgets/map/pin_layer.dart';
import '../widgets/student_profile_scope.dart';

/// The interactive campus map: tap a building for room availability,
/// long-press to drop a private or public pin, search, and filter pins.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.pinService, this.clock = DateTime.now});

  final PinService? pinService;
  final DateTime Function() clock;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final TransformationController _controller = TransformationController();
  final TextEditingController _searchController = TextEditingController();
  late final PinService _pins = widget.pinService ?? PinService();

  Size _viewport = Size.zero;
  double _fitWidth = 1;
  double _fitAll = 1;

  String? _selectedId;
  MapFilter _filter = MapFilter.all;
  String _query = '';

  bool _focusHandled = false;

  String? _streamUid;
  Stream<List<MapPin>>? _pinStream;

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ───────────── map helpers ─────────────

  Matrix4 _fitMatrix() {
    final dx = (_viewport.width - kMapSize.width * _fitAll) / 2;
    final dy = (_viewport.height - kMapSize.height * _fitAll) / 2;
    return Matrix4.diagonal3Values(_fitAll, _fitAll, 1)
      ..setTranslationRaw(dx, dy, 0);
  }

  /// Centres the view on [point] (map units), zooming in if needed.
  void _zoomTo(Offset point) {
    final current = _controller.value.getMaxScaleOnAxis();
    final scale = math.max(current, _fitWidth * 2.5);
    _controller.value = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(
        _viewport.width / 2 - point.dx * scale,
        _viewport.height / 2 - point.dy * scale,
        0,
      );
  }

  /// Other screens open the map with a building id as the route argument
  /// (for example "Show on map" on an event notice).
  void _focusRequestedBuilding() {
    if (_focusHandled) return;
    _focusHandled = true;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is! String) return;
    for (final shape in kShapes) {
      if (shape.id == arg) {
        _zoomTo(shape.bounds.center);
        setState(() => _selectedId = shape.id);
        return;
      }
    }
  }

  Offset _clampToMap(Offset p) => Offset(
    p.dx.clamp(0, kMapSize.width).toDouble(),
    p.dy.clamp(0, kMapSize.height).toDouble(),
  );

  // ───────────── taps ─────────────

  void _onShapeTapped(MapShape shape) {
    setState(() => _selectedId = shape.id);
    showBuildingSheet(context, shape).then((_) {
      // Sheet closed: remove the highlight from the map.
      if (mounted) setState(() => _selectedId = null);
    });
  }

  void _handleTap(Offset mapPosition) {
    // Topmost shape first. Only buildings that have rooms count.
    for (final shape in kShapes.reversed) {
      if (shape.tappable && shape.path.contains(mapPosition)) {
        _onShapeTapped(shape);
        return;
      }
    }
    if (_selectedId != null) setState(() => _selectedId = null);
  }

  // ───────────── pins ─────────────

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addPinAt(Offset mapPosition) async {
    final profile = StudentProfileScope.of(context);
    if (profile == null) {
      _message('Sign in to add pins.');
      return;
    }
    final draft = await showPinFormSheet(context);
    if (draft == null || !mounted) return;

    final now = widget.clock();
    final point = _clampToMap(mapPosition);
    try {
      await _pins.add(
        MapPin(
          id: '',
          ownerUid: profile.uid,
          ownerName: profile.name,
          title: draft.title,
          note: draft.note,
          category: draft.category,
          x: point.dx,
          y: point.dy,
          isPublic: draft.isPublic,
          createdAt: now,
          expiresAt: MapPin.expiryFor(draft.category, now),
        ),
      );
      _message(draft.isPublic ? 'Public pin added.' : 'Private pin added.');
    } catch (error) {
      _message('Could not add pin: $error');
    }
  }

  void _addPinAtCenter() => _addPinAt(
    _controller.toScene(Offset(_viewport.width / 2, _viewport.height / 2)),
  );

  Future<void> _openPin(MapPin pin) async {
    final uid = StudentProfileScope.of(context)?.uid;
    final isOwner = uid != null && pin.ownerUid == uid;
    final action = await showPinDetailSheet(
      context,
      pin,
      isOwner: isOwner,
      now: widget.clock(),
    );
    if (action == null || !mounted) return;
    try {
      switch (action) {
        case PinAction.edit:
          final draft = await showPinFormSheet(
            context,
            initial: PinDraft(
              title: pin.title,
              note: pin.note,
              category: pin.category,
              isPublic: pin.isPublic,
            ),
          );
          if (draft == null) return;
          await _pins.update(
            pin.id,
            title: draft.title,
            note: draft.note,
            category: draft.category,
            isPublic: draft.isPublic,
          );
          _message('Pin updated.');
        case PinAction.delete:
          final ok = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Delete this pin?'),
              content: Text('"${pin.title}" will be removed from the map.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Delete'),
                ),
              ],
            ),
          );
          if (ok != true) return;
          await _pins.delete(pin.id);
          _message('Pin deleted.');
        case PinAction.report:
          if (uid == null) return;
          await _pins.report(
            pinId: pin.id,
            pinTitle: pin.title,
            reporterUid: uid,
          );
          _message('Thanks. An admin will review this pin.');
      }
    } catch (error) {
      _message('Something went wrong: $error');
    }
  }

  // ───────────── search ─────────────

  void _openResult(MapSearchResult result) {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedId = result.shape?.id;
    });
    final target = result.pin != null
        ? Offset(result.pin!.x, result.pin!.y)
        : result.shape!.bounds.center;
    _zoomTo(target);
  }

  Widget _searchResults(List<MapPin> pins) {
    final results = searchMap(_query, kShapes, pins);
    return Card(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      child: results.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                'No match for "$_query"',
                style: context.textStyles.bodyMedium,
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final r in results)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      r.pin != null ? Icons.place_outlined : Icons.apartment,
                    ),
                    title: Text(r.title),
                    subtitle: Text(r.subtitle),
                    onTap: () => _openResult(r),
                  ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = StudentProfileScope.of(context)?.uid;
    if (_pinStream == null || _streamUid != uid) {
      _streamUid = uid;
      _pinStream = _pins.watchVisible(uid);
    }

    return AppShell(
      selectedTab: 1,
      selectedDrawerSection: 1,
      backgroundColor: kOutsideColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPinAtCenter,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Pin'),
        tooltip: 'Add a pin at the centre of the map',
      ),
      child: StreamBuilder<List<MapPin>>(
        stream: _pinStream,
        builder: (context, snapshot) {
          final allPins = snapshot.data ?? const <MapPin>[];
          final shown = visiblePins(allPins, _filter, uid, widget.clock());
          return Stack(
            children: [
              _map(),
              PinLayer(
                controller: _controller,
                pins: shown,
                onPinTap: _openPin,
              ),
              Positioned(
                left: AppSpacing.gutterSm,
                right: AppSpacing.gutterSm,
                top: AppSpacing.sm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSearchField(
                      controller: _searchController,
                      hintText: 'Search buildings, rooms, pins',
                      onChanged: (text) => setState(() => _query = text),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilterChipBar<MapFilter>(
                      padding: EdgeInsets.zero,
                      selected: _filter,
                      onSelected: (v) => setState(() => _filter = v),
                      options: const [
                        FilterOption(value: MapFilter.all, label: 'All'),
                        FilterOption(
                          value: MapFilter.buildings,
                          label: 'Buildings',
                        ),
                        FilterOption(value: MapFilter.myPins, label: 'My pins'),
                        FilterOption(
                          value: MapFilter.publicPins,
                          label: 'Public',
                        ),
                        FilterOption(
                          value: MapFilter.studySpots,
                          label: 'Study spots',
                        ),
                      ],
                    ),
                    if (_query.isNotEmpty) _searchResults(allPins),
                  ],
                ),
              ),
              Positioned(
                left: AppSpacing.gutterSm,
                bottom: AppSpacing.gutterSm,
                child: FloatingActionButton.small(
                  heroTag: 'recenter',
                  tooltip: 'Show whole campus',
                  onPressed: () => _controller.value = _fitMatrix(),
                  child: const Icon(Icons.my_location),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _map() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;

        // Scale at which the map's full WIDTH fits the screen.
        _fitWidth = viewport.width / kMapSize.width;

        // Scale at which the WHOLE map (width AND height) fits the screen.
        // This is the most zoomed-out the user can go.
        _fitAll = math.min(_fitWidth, viewport.height / kMapSize.height);

        // When zoomed all the way out, the map is smaller than the screen
        // on one axis. These margins (in map units) make the allowed area
        // exactly as big as the screen at that zoom, so the map can sit
        // centered. They are finite, so scrolling is still not infinite.
        final slackX = math.max(0.0, viewport.width / _fitAll - kMapSize.width);
        final slackY = math.max(
          0.0,
          viewport.height / _fitAll - kMapSize.height,
        );

        // Start fully zoomed out and centered. Re-run when the screen size
        // changes (rotation).
        if (_viewport != viewport) {
          _viewport = viewport;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _controller.value = _fitMatrix();
            _focusRequestedBuilding();
          });
        }

        return InteractiveViewer(
          transformationController: _controller,
          constrained: false, // the map keeps its real, taller-than-screen size
          minScale: _fitAll, // zoom out until the whole map is visible
          maxScale: _fitWidth * 10,
          boundaryMargin: EdgeInsets.symmetric(
            horizontal: slackX / 2,
            vertical: slackY / 2,
          ),
          child: SizedBox(
            width: kMapSize.width,
            height: kMapSize.height,
            child: GestureDetector(
              onTapUp: (details) => _handleTap(details.localPosition),
              onLongPressStart: (details) {
                HapticFeedback.mediumImpact();
                _addPinAt(details.localPosition);
              },
              child: CustomPaint(
                size: kMapSize,
                painter: CampusMapPainter(selectedId: _selectedId),
              ),
            ),
          ),
        );
      },
    );
  }
}
