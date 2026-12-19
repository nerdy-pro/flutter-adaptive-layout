import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_adaptive_layout_example/demo/preview.dart';
import 'package:flutter_adaptive_layout_example/src/material.dart';

void main() => runApp(const Playground());

const _indigo = Color(0xFF5046E5);
const _ink = Color(0xFF1F2338);
const _slate = Color(0xFF616880);
const _line = Color(0xFFE2E5EF);
const _hint = TextStyle(color: _slate, height: 1.45, fontSize: 13);
const _heading =
    TextStyle(color: _ink, fontWeight: FontWeight.w700, fontSize: 16);
const _label =
    TextStyle(color: _ink, fontWeight: FontWeight.w500, fontSize: 14);
const _minimum = 280;
const _maximum = 1440;

/// An interactive comparison of [AdaptiveLayout] and [AdaptiveLayout.container].
class Playground extends StatelessWidget {
  /// Starts with the default breakpoints in screen mode.
  const Playground({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AdaptiveLayout Playground',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        colorScheme:
            ColorScheme.fromSeed(seedColor: _indigo).copyWith(primary: _indigo),
        dividerColor: _line,
        sliderTheme: SliderThemeData(
          trackHeight: 4,
          activeTrackColor: _indigo,
          inactiveTrackColor: _line,
          trackShape: const RoundedRectSliderTrackShape(),
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          tickMarkShape: SliderTickMarkShape.noTickMark,
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
            foregroundColor: _ink,
            backgroundColor: Colors.white,
            side: const BorderSide(color: _line),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
      ),
      home: const Scaffold(body: SafeArea(child: _Workspace())),
    );
  }
}

class _Workspace extends StatefulWidget {
  const _Workspace();

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  int _width = 880, _height = 560;
  int _small = 400, _medium = 600;
  bool _container = false;
  int _fadeMs = 0;
  bool _reduceMotion = false;
  int get _extent => _container ? _width : math.min(_width, _height);

  void _reset() => setState(() {
        _width = 880;
        _height = 560;
        _small = 400;
        _medium = 600;
        _container = false;
        _fadeMs = 0;
        _reduceMotion = false;
      });

  void _rotate() => setState(() {
        final width = _width;
        _width = _height;
        _height = width;
      });

  void _jump(int extent) => setState(() {
        if (_container) {
          _width = extent;
        } else if (_width <= _height) {
          _width = extent;
          _height = math.max(_height, extent);
        } else {
          _height = extent;
          _width = math.max(_width, extent);
        }
      });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final narrow = box.maxWidth < 800;
      final canvas = _canvas();
      final controls = _controls(compact: narrow || box.maxHeight < 1000);
      final header = _header(narrow);
      const divider = Divider(height: 1, color: _line);
      if (box.maxHeight < (narrow ? 520 : 300)) {
        return SingleChildScrollView(
          child: Column(children: [
            header,
            divider,
            SizedBox(height: 340, child: canvas),
            divider,
            controls,
          ]),
        );
      }
      final panel = SingleChildScrollView(child: controls);
      return Column(children: [
        header,
        divider,
        if (narrow) ...[
          SizedBox(height: math.min(460, box.maxHeight * 0.5), child: canvas),
          divider,
          Expanded(child: panel),
        ] else
          Expanded(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: canvas),
              const VerticalDivider(width: 1, color: _line),
              SizedBox(width: 348, child: panel),
            ]),
          ),
      ]);
    });
  }

  Widget _header(bool narrow) {
    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: narrow ? 16 : 28, vertical: narrow ? 6 : 10),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: _indigo, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.view_quilt_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Row(children: [
              const Text('AdaptiveLayout',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      color: _ink,
                      letterSpacing: -0.5)),
              if (!narrow) ...[
                const Text('   /   ',
                    style: TextStyle(color: Color(0xFFC0C4D3), fontSize: 20)),
                const Text('Playground',
                    style: TextStyle(color: _slate, fontSize: 17)),
              ],
            ]),
          ),
        ),
        TextButton.icon(
          onPressed: _reset,
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Reset'),
        ),
      ]),
    );
  }

  Widget _controls({required bool compact}) {
    final systemReducesMotion = MediaQuery.of(context).disableAnimations;
    final sectionBreak = Divider(height: compact ? 20 : 36, color: _line);
    final gap = SizedBox(height: compact ? 8 : 14);

    Widget segment(bool container, IconData icon, String title) {
      final active = _container == container;
      return Expanded(
        child: MergeSemantics(
          child: Semantics(
            selected: active,
            child: TextButton.icon(
              onPressed: () => setState(() => _container = container),
              style: TextButton.styleFrom(
                foregroundColor: active ? _indigo : _slate,
                backgroundColor: active ? Colors.white : null,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              icon: Icon(icon, size: 18),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding:
          EdgeInsets.symmetric(horizontal: 24, vertical: compact ? 14 : 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Sizing mode', style: _heading),
        gap,
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: const Color(0xFFF0F1F7),
              borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            segment(false, Icons.devices_rounded, 'Screen'),
            segment(true, Icons.view_sidebar_outlined, 'Container'),
          ]),
        ),
        gap,
        Text(
          _container
              ? 'Uses the available width. Rotating can change the layout.'
              : 'Uses the shortest side. Rotating keeps the same layout.',
          style: _hint,
        ),
        sectionBreak,
        const Text('Dimensions', style: _heading),
        gap,
        _slider('Width', _width, (v) => _width = v),
        gap,
        _slider('Height', _height, (v) => _height = v),
        sectionBreak,
        const Text('Breakpoints', style: _heading),
        gap,
        _slider('Small', _small, (v) => _small = math.min(v, _medium),
            breakpoint: true),
        gap,
        _slider('Medium', _medium, (v) => _medium = math.max(v, _small),
            breakpoint: true),
        sectionBreak,
        const Text('Try a boundary', style: _heading),
        const SizedBox(height: 8),
        Text(
          _small == _medium
              ? 'Equal limits skip medium. Try the limit, then one pixel more.'
              : 'The limit belongs to the smaller layout. Try one pixel more.',
          style: _hint,
        ),
        gap,
        Row(children: [
          for (final value in {_small, _small + 1, _medium, _medium + 1}) ...[
            if (value != _small) const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _jump(value),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: _indigo,
                  backgroundColor:
                      value == _extent ? const Color(0xFFEEEDFF) : null,
                  side: value == _extent
                      ? const BorderSide(color: _indigo)
                      : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('$value',
                      semanticsLabel:
                          'Set ${_container ? "width" : "shortest side"} to $value pixels'),
                ),
              ),
            ),
          ],
        ]),
        sectionBreak,
        const Text('Motion', style: _heading),
        gap,
        _labeledSlider(
          'Fade duration',
          _fadeMs == 0 ? 'Instant' : '$_fadeMs ms',
          Slider(
            key: const Key('duration'),
            value: _fadeMs.toDouble(),
            max: 1000,
            divisions: 20,
            semanticFormatterCallback: (v) =>
                v == 0 ? 'Instant' : '${v.round()} milliseconds',
            onChanged: (v) => setState(() => _fadeMs = v.round()),
          ),
        ),
        SwitchListTile(
          key: const Key('reduce-motion'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Reduce motion', style: _label),
          subtitle: systemReducesMotion
              ? const Text('Enabled on this device.', style: _hint)
              : null,
          value: systemReducesMotion || _reduceMotion,
          onChanged: systemReducesMotion
              ? null
              : (value) => setState(() => _reduceMotion = value),
        ),
      ]),
    );
  }

  Widget _slider(String label, int value, ValueChanged<int> update,
      {bool breakpoint = false}) {
    // Keep room for the shortcut one pixel beyond the upper breakpoint.
    final max = breakpoint ? 1000 : _maximum;
    return _labeledSlider(
      label,
      '${breakpoint ? "≤ " : ""}$value px',
      Slider(
        key: Key(label.toLowerCase()),
        value: value.toDouble(),
        min: _minimum.toDouble(),
        max: max.toDouble(),
        divisions: max - _minimum,
        semanticFormatterCallback: (v) => '${v.round()} pixels',
        onChanged: (v) => setState(() => update(v.round())),
      ),
      semanticsLabel: breakpoint ? '$label breakpoint' : label,
    );
  }

  Widget _labeledSlider(String label, String value, Slider slider,
      {String? semanticsLabel}) {
    return MergeSemantics(
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, semanticsLabel: semanticsLabel, style: _label),
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ExcludeSemantics(
                child: Text(value,
                    style: const TextStyle(
                        color: _slate,
                        fontFeatures: [ui.FontFeature.tabularFigures()])),
              ),
            ),
          ),
        ]),
        slider,
      ]),
    );
  }

  Widget _canvas() {
    return ColoredBox(
      color: const Color(0xFFF5F6FC),
      child: CustomPaint(
        painter: const _Dots(),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: Row(children: [
              const Icon(Icons.straighten_rounded, size: 18, color: _slate),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                      '${_container ? "Width" : "Shortest side"}  ·  $_extent px',
                      style: const TextStyle(
                          color: _slate, fontWeight: FontWeight.w500)),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _rotate,
                icon: const Icon(Icons.screen_rotation_outlined, size: 18),
                label: const Text('Rotate'),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 50),
              child: LayoutBuilder(builder: _viewport),
            ),
          ),
        ]),
      ),
    );
  }

  // Freeze the zoom while dragging inwards so the handle follows the pointer.
  double? _dragScale;
  late Offset _dragStart;
  late Size _dragSize;

  void _resize(DragUpdateDetails event) {
    // A centred frame moves both edges by the same amount.
    final delta = (event.globalPosition - _dragStart) * (2 / _dragScale!);
    setState(() {
      _width = (_dragSize.width + delta.dx).round().clamp(_minimum, _maximum);
      _height = (_dragSize.height + delta.dy).round().clamp(_minimum, _maximum);
    });
  }

  void _finishDrag() => setState(() => _dragScale = null);

  Widget _viewport(BuildContext context, BoxConstraints box) {
    final size = Size(_width.toDouble(), _height.toDouble());
    if (box.biggest.shortestSide <= 44) return const SizedBox.shrink();
    final available = const EdgeInsets.all(22).deflateSize(box.biggest);
    final scale = math.min(
      _dragScale ?? 1.0,
      math.min(available.width / size.width, available.height / size.height),
    );
    final fitted = size * scale;
    final captionWidth = box.maxWidth / scale;

    Widget frame(ScreenSize category) {
      return Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14 / scale),
          child: TrailPreview(category),
        ),
        // The builder owns the readout, so its label always matches the sample.
        Positioned(
          top: size.height + 22 / scale,
          left: (size.width - captionWidth) / 2,
          width: captionWidth,
          height: 32 / scale,
          child: Semantics(
            liveRegion: true,
            child: FittedBox(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: const Color(0xFFE6E4FF),
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
                  child: Text(
                    const ['Small', 'Medium', 'Large'][category.index],
                    key: const Key('category'),
                    style: const TextStyle(
                        color: _indigo, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 12),
                Text('$_width × $_height',
                    key: const Key('dimensions'), style: _hint),
              ]),
            ),
          ),
        ),
      ]);
    }

    Widget small(BuildContext context, Widget? child) =>
        frame(ScreenSize.small);
    Widget medium(BuildContext context, Widget? child) =>
        frame(ScreenSize.medium);
    Widget large(BuildContext context, Widget? child) =>
        frame(ScreenSize.large);

    // Keep the simulated constraints and MediaQuery in logical pixels.
    // Only the finished preview is scaled to fit the available canvas.
    final media = MediaQuery.of(context);
    final duration = Duration(milliseconds: _fadeMs);
    final preview = SizedBox.fromSize(
      key: const Key('viewport'),
      size: size,
      child: MediaQuery(
        data: media.copyWith(
          size: size,
          disableAnimations: media.disableAnimations || _reduceMotion,
        ),
        child: BreakpointsSetting(
          smallScreenBreakpoint: _small,
          mediumScreenBreakpoint: _medium,
          child: _container
              ? AdaptiveLayout.container(
                  transitionDuration: duration,
                  smallBuilder: small,
                  mediumBuilder: medium,
                  largeBuilder: large)
              : AdaptiveLayout(
                  transitionDuration: duration,
                  smallBuilder: small,
                  mediumBuilder: medium,
                  largeBuilder: large),
        ),
      ),
    );
    return Center(
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          margin: const EdgeInsets.all(22),
          width: fitted.width,
          height: fitted.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x141C2147),
                  offset: Offset(0, 10),
                  blurRadius: 24),
              BoxShadow(color: Color(0x141C2147), spreadRadius: 1),
            ],
          ),
          child: FittedBox(child: preview),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeUpLeftDownRight,
            child: GestureDetector(
              key: const Key('resize'),
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onPanStart: (event) {
                _dragStart = event.globalPosition;
                _dragScale = scale;
                _dragSize = size;
              },
              onPanUpdate: _resize,
              onPanEnd: (_) => _finishDrag(),
              onPanCancel: _finishDrag,
              child: const SizedBox.square(
                dimension: 44,
                child: Center(
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: _indigo,
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: Icon(Icons.open_in_full_rounded,
                          color: Colors.white, size: 17),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Dots extends CustomPainter {
  const _Dots();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFD9DDEB);
    for (double y = 10; y < size.height; y += 20) {
      for (double x = 10; x < size.width; x += 20) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dots oldDelegate) => false;
}
