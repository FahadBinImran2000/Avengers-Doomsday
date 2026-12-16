import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AnimatedSvgLogo extends StatefulWidget {
  const AnimatedSvgLogo({
    super.key,
    required this.assetPath,
    required this.progress,
    required this.width,
    this.onReady,
  });

  final String assetPath;
  final Animation<double> progress;
  final double width;
  final VoidCallback? onReady;

  @override
  State<AnimatedSvgLogo> createState() => _AnimatedSvgLogoState();
}

class _AnimatedSvgLogoState extends State<AnimatedSvgLogo> {
  PictureInfo? _pictureInfo;
  _OutlineModel? _outlineModel;
  bool _loadStarted = false;
  bool _disposed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadStarted) {
      _loadStarted = true;
      _loadAssets(context);
    }
  }

  Future<void> _loadAssets(BuildContext context) async {
    final loader = SvgAssetLoader(widget.assetPath);
    final xmlFuture = rootBundle.loadString(widget.assetPath);
    final picFuture = vg.loadPicture(loader, context);

    final xmlText = await xmlFuture;
    final parsedOutlines = await compute(_parseOutlinesInIsolate, xmlText);
    final picInfo = await picFuture;

    if (_disposed || !mounted) {
      picInfo.picture.dispose();
      return;
    }

    final outlineModel = _buildOutlineModel(parsedOutlines);
    setState(() {
      _pictureInfo = picInfo;
      _outlineModel = outlineModel;
    });
    widget.onReady?.call();
  }

  @override
  void dispose() {
    _disposed = true;
    _pictureInfo?.picture.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picInfo = _pictureInfo;
    final outline = _outlineModel;
    final aspect = picInfo != null
        ? picInfo.size.height / picInfo.size.width
        : (390.0 / 1002.0);
    final height = widget.width * aspect;

    if (picInfo == null || outline == null) {
      return SizedBox(width: widget.width, height: height);
    }

    return SizedBox(
      width: widget.width,
      height: height,
      child: AnimatedBuilder(
        animation: widget.progress,
        builder: (context, _) {
          return CustomPaint(
            size: Size(widget.width, height),
            painter: _AnimatedSvgLogoPainter(
              pictureInfo: picInfo,
              outline: outline,
              progress: widget.progress.value,
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedSvgLogoPainter extends CustomPainter {
  const _AnimatedSvgLogoPainter({
    required this.pictureInfo,
    required this.outline,
    required this.progress,
  });

  final PictureInfo pictureInfo;
  final _OutlineModel outline;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final svgSize = pictureInfo.size;
    final scale = size.width / svgSize.width;
    canvas.save();
    canvas.scale(scale, scale);

    final t = progress.clamp(0.0, 1.0);
    if (t >= 0.999) {
      canvas.drawPicture(pictureInfo.picture);
      canvas.restore();
      return;
    }

    if (t <= 0.001) {
      canvas.restore();
      return;
    }

    final waveHead = -0.08 + t * 1.24;
    final w = svgSize.width;
    final h = svgSize.height;
    final fullBounds = Rect.fromLTWH(0, 0, w, h);

    if (outline.clipPath != null) {
      final baseRevealX = ((waveHead + 0.03) * w).clamp(0.0, w + 8);
      final baseFeather = w * 0.14;
      canvas.saveLayer(fullBounds, Paint());
      canvas.drawPath(
        outline.clipPath!,
        Paint()
          ..color = const Color(0xFF0B2F22).withValues(alpha: 0.72)
          ..style = PaintingStyle.fill,
      );
      _applyLeftToRightMask(canvas, fullBounds, baseRevealX, baseFeather);
      canvas.restore();
    }

    final fillRevealX = (waveHead * w).clamp(0.0, w + 8);
    final fillFeather = w * 0.13;
    canvas.saveLayer(fullBounds, Paint());
    canvas.drawPicture(pictureInfo.picture);
    _applyLeftToRightMask(canvas, fullBounds, fillRevealX, fillFeather);
    canvas.restore();

    _paintWireframeTraces(canvas, waveHead, w);

    canvas.restore();
  }

  void _applyLeftToRightMask(
    Canvas canvas,
    Rect bounds,
    double revealX,
    double featherWidth,
  ) {
    final x0 = revealX - featherWidth;
    final x1 = math.max(x0 + 1.0, revealX);
    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          Offset(x0, 0),
          Offset(x1, 0),
          const [Colors.white, Colors.transparent],
        ),
    );
  }

  void _paintWireframeTraces(Canvas canvas, double waveHead, double width) {
    final globalWireFade =
        (1.0 - ((waveHead - 0.96) / 0.20)).clamp(0.0, 1.0);
    if (globalWireFade <= 0.01) return;

    final glowStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final coreStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final trace in outline.traces) {
      final startX = trace.bounds.left / width;
      final endX = trace.bounds.right / width;

      if (trace.isWide) {
        final sweepCenter = waveHead * width;
        final halfBand = width * 0.13;
        final strokeAlpha = 0.85 * globalWireFade;
        final shader = ui.Gradient.linear(
          Offset(sweepCenter - halfBand, 0),
          Offset(sweepCenter + halfBand, 0),
          [
            Colors.transparent,
            const Color(0xFF39A874).withValues(alpha: strokeAlpha * 0.65),
            const Color(0xFFD9FCF0).withValues(alpha: strokeAlpha),
            const Color(0xFF39A874).withValues(alpha: strokeAlpha * 0.55),
            Colors.transparent,
          ],
          const [0.0, 0.25, 0.52, 0.78, 1.0],
        );
        canvas.drawPath(
          trace.path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.9
            ..shader = shader,
        );
        continue;
      }

      final subStart = startX * 0.86;
      final subEnd = math.max(subStart + 0.08, endX * 0.90 + 0.05);
      final drawT = ((waveHead - subStart) / (subEnd - subStart)).clamp(0.0, 1.0);
      if (drawT <= 0.005) continue;

      final settleFade =
          (1.0 - ((waveHead - (subEnd + 0.05)) / 0.18)).clamp(0.0, 1.0);
      final alpha = settleFade * globalWireFade;
      if (alpha <= 0.01) continue;

      final partial = trace.extractPartial(drawT);
      glowStroke.color =
          const Color(0xFF2FA36D).withValues(alpha: 0.42 * alpha);
      coreStroke.color =
          const Color(0xFFC8F7E5).withValues(alpha: 0.88 * alpha);

      canvas.drawPath(partial, glowStroke);
      canvas.drawPath(partial, coreStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedSvgLogoPainter oldDelegate) {
    return oldDelegate.pictureInfo != pictureInfo ||
        oldDelegate.outline != outline ||
        oldDelegate.progress != progress;
  }
}

class _OutlinePathRaw {
  const _OutlinePathRaw({
    required this.d,
    required this.evenOdd,
    required this.isClipDef,
    required this.tx,
    required this.ty,
    required this.sx,
    required this.sy,
  });

  final String d;
  final bool evenOdd;
  final bool isClipDef;
  final double tx, ty, sx, sy;
}

class _TraceItem {
  _TraceItem({
    required this.path,
    required this.bounds,
    required this.metrics,
    required this.totalLength,
    required this.isWide,
  });

  final ui.Path path;
  final Rect bounds;
  final List<ui.PathMetric> metrics;
  final double totalLength;
  final bool isWide;

  ui.Path extractPartial(double fraction) {
    if (fraction >= 0.999) return path;
    final target = totalLength * fraction;
    final out = ui.Path();
    var remaining = target;
    for (final m in metrics) {
      if (remaining <= 0) break;
      final len = m.length;
      if (remaining >= len) {
        out.addPath(m.extractPath(0, len), Offset.zero);
        remaining -= len;
      } else {
        out.addPath(m.extractPath(0, remaining), Offset.zero);
        remaining = 0;
      }
    }
    return out;
  }
}

class _OutlineModel {
  const _OutlineModel({
    required this.clipPath,
    required this.traces,
  });

  final ui.Path? clipPath;
  final List<_TraceItem> traces;
}

final RegExp _attrPairRegex =
    RegExp(r'([a-zA-Z0-9:_-]+)\s*=\s*"([^"]*)"', dotAll: true);

List<_OutlinePathRaw> _parseOutlinesInIsolate(String xml) {
  final result = <_OutlinePathRaw>[];
  final tagRegex = RegExp(r'<(/?)([a-zA-Z0-9:_-]+)([^>]*?)(/?)>', dotAll: true);
  final stack = <({
    String tag,
    bool isClipDef,
    bool inClip,
    double tx,
    double ty,
    double sx,
    double sy,
  })>[];

  bool curIsClipDef() => stack.any((e) => e.isClipDef);
  bool curInClip() => stack.any((e) => e.inClip);
  ({double tx, double ty, double sx, double sy}) curTransform() {
    var tx = 0.0, ty = 0.0, sx = 1.0, sy = 1.0;
    for (final e in stack) {
      tx += sx * e.tx;
      ty += sy * e.ty;
      sx *= e.sx;
      sy *= e.sy;
    }
    return (tx: tx, ty: ty, sx: sx, sy: sy);
  }

  for (final m in tagRegex.allMatches(xml)) {
    final isClose = m.group(1) == '/';
    final tag = m.group(2)!;
    final attrs = m.group(3) ?? '';
    final selfClose = m.group(4) == '/';

    if (isClose) {
      for (var i = stack.length - 1; i >= 0; i--) {
        if (stack[i].tag == tag) {
          stack.removeRange(i, stack.length);
          break;
        }
      }
      continue;
    }

    final attrMap = <String, String>{};
    for (final am in _attrPairRegex.allMatches(attrs)) {
      attrMap[am.group(1)!] = am.group(2)!;
    }

    final t = _parseSimpleTransform(attrMap['transform']);
    final isClipDef = tag == 'clipPath';
    final inClip = attrMap.containsKey('clip-path');

    if (!selfClose) {
      stack.add((
        tag: tag,
        isClipDef: isClipDef,
        inClip: inClip,
        tx: t.tx,
        ty: t.ty,
        sx: t.sx,
        sy: t.sy,
      ));
    }

    if (tag == 'path') {
      final isInsideClipGroup = curInClip() || inClip;
      final isClip = curIsClipDef() || isClipDef;
      final fillOpacity = double.tryParse(attrMap['fill-opacity'] ?? '1') ?? 1;

      if (isInsideClipGroup) continue;
      if (!isClip && fillOpacity < 0.99) continue;

      final d = attrMap['d'];
      if (d == null || d.isEmpty) continue;

      final parentT = curTransform();
      final effTx = selfClose ? parentT.tx + parentT.sx * t.tx : parentT.tx;
      final effTy = selfClose ? parentT.ty + parentT.sy * t.ty : parentT.ty;
      final effSx = selfClose ? parentT.sx * t.sx : parentT.sx;
      final effSy = selfClose ? parentT.sy * t.sy : parentT.sy;

      result.add(_OutlinePathRaw(
        d: d,
        evenOdd: attrMap['fill-rule'] == 'evenodd',
        isClipDef: isClip,
        tx: effTx,
        ty: effTy,
        sx: effSx,
        sy: effSy,
      ));
    }
  }

  return result;
}

({double tx, double ty, double sx, double sy}) _parseSimpleTransform(
  String? raw,
) {
  var tx = 0.0, ty = 0.0, sx = 1.0, sy = 1.0;
  if (raw == null || raw.isEmpty) return (tx: tx, ty: ty, sx: sx, sy: sy);
  final opRegex = RegExp(r'(translate|scale)\(([^)]+)\)');
  for (final m in opRegex.allMatches(raw)) {
    final op = m.group(1);
    final nums = m
        .group(2)!
        .trim()
        .split(RegExp(r'[\s,]+'))
        .map(double.tryParse)
        .whereType<double>()
        .toList();
    if (op == 'translate' && nums.isNotEmpty) {
      final x = nums[0];
      final y = nums.length > 1 ? nums[1] : 0.0;
      tx += sx * x;
      ty += sy * y;
    } else if (op == 'scale' && nums.isNotEmpty) {
      final x = nums[0];
      final y = nums.length > 1 ? nums[1] : x;
      sx *= x;
      sy *= y;
    }
  }
  return (tx: tx, ty: ty, sx: sx, sy: sy);
}

_OutlineModel _buildOutlineModel(List<_OutlinePathRaw> items) {
  ui.Path? clipPath;
  final traces = <_TraceItem>[];

  for (final item in items) {
    final subpaths = _splitSvgPathSubpaths(
      item.d,
      tx: item.tx,
      ty: item.ty,
      sx: item.sx,
      sy: item.sy,
      evenOdd: item.evenOdd,
    );
    if (subpaths.isEmpty) continue;

    if (item.isClipDef) {
      final combined = ui.Path()
        ..fillType = item.evenOdd ? PathFillType.evenOdd : PathFillType.nonZero;
      for (final sp in subpaths) {
        combined.addPath(sp, Offset.zero);
        _addTraceIfValid(sp, traces, wideThreshold: 220.0);
      }
      clipPath = combined;
    } else {
      for (final sp in subpaths) {
        _addTraceIfValid(sp, traces, wideThreshold: 9999.0);
      }
    }
  }

  traces.sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
  return _OutlineModel(clipPath: clipPath, traces: traces);
}

void _addTraceIfValid(
  ui.Path path,
  List<_TraceItem> traces, {
  required double wideThreshold,
}) {
  final bounds = path.getBounds();
  if (bounds.width < 1.5 && bounds.height < 1.5) return;
  final metrics = path.computeMetrics().toList();
  var total = 0.0;
  for (final m in metrics) {
    total += m.length;
  }
  if (total < 4.0) return;
  traces.add(_TraceItem(
    path: path,
    bounds: bounds,
    metrics: metrics,
    totalLength: total,
    isWide: bounds.width > wideThreshold,
  ));
}

List<ui.Path> _splitSvgPathSubpaths(
  String d, {
  required double tx,
  required double ty,
  required double sx,
  required double sy,
  required bool evenOdd,
}) {
  final result = <ui.Path>[];
  ui.Path? curPath;

  var i = 0;
  final n = d.length;
  var curX = 0.0, curY = 0.0;
  var startX = 0.0, startY = 0.0;
  var lastCtrlX = 0.0, lastCtrlY = 0.0;
  var lastCmd = '';
  var cmd = '';

  @pragma('vm:prefer-inline')
  double px(double x) => tx + x * sx;
  @pragma('vm:prefer-inline')
  double py(double y) => ty + y * sy;

  void skipWs() {
    while (i < n) {
      final code = d.codeUnitAt(i);
      if (code == 32 || code == 9 || code == 10 || code == 13 || code == 44) {
        i++;
      } else {
        break;
      }
    }
  }

  bool isCmdChar(int code) =>
      (code >= 65 && code <= 90) || (code >= 97 && code <= 122);

  bool hasNumber() {
    skipWs();
    if (i >= n) return false;
    final code = d.codeUnitAt(i);
    if (code == 69 || code == 101) return false;
    return !isCmdChar(code);
  }

  double nextNumber() {
    skipWs();
    final start = i;
    if (i < n && (d.codeUnitAt(i) == 43 || d.codeUnitAt(i) == 45)) i++;
    var seenDot = false;
    while (i < n) {
      final code = d.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        i++;
      } else if (code == 46 && !seenDot) {
        seenDot = true;
        i++;
      } else if ((code == 101 || code == 69) && i > start) {
        i++;
        if (i < n && (d.codeUnitAt(i) == 43 || d.codeUnitAt(i) == 45)) i++;
      } else {
        break;
      }
    }
    return double.parse(d.substring(start, i));
  }

  void flushPath() {
    final finished = curPath;
    if (finished != null) {
      result.add(finished);
      curPath = null;
    }
  }

  void ensurePath() {
    curPath ??= ui.Path()
      ..fillType = evenOdd ? PathFillType.evenOdd : PathFillType.nonZero;
  }

  while (true) {
    skipWs();
    if (i >= n) break;
    final code = d.codeUnitAt(i);
    if (isCmdChar(code)) {
      cmd = d[i];
      i++;
    } else if (cmd.isEmpty) {
      break;
    }

    if (cmd == 'Z' || cmd == 'z') {
      curPath?.close();
      curX = startX;
      curY = startY;
      lastCtrlX = curX;
      lastCtrlY = curY;
      lastCmd = cmd;
      flushPath();
      continue;
    }

    switch (cmd) {
      case 'M':
      case 'm':
        final isRel = cmd == 'm';
        var first = true;
        while (hasNumber()) {
          final x = nextNumber() + (isRel ? curX : 0.0);
          final y = nextNumber() + (isRel ? curY : 0.0);
          if (first) {
            flushPath();
            ensurePath();
            curPath!.moveTo(px(x), py(y));
            startX = x;
            startY = y;
            first = false;
          } else {
            ensurePath();
            curPath!.lineTo(px(x), py(y));
          }
          curX = x;
          curY = y;
          lastCtrlX = curX;
          lastCtrlY = curY;
        }
        lastCmd = cmd;
        break;

      case 'L':
      case 'l':
        final isRel = cmd == 'l';
        ensurePath();
        while (hasNumber()) {
          final x = nextNumber() + (isRel ? curX : 0.0);
          final y = nextNumber() + (isRel ? curY : 0.0);
          curPath!.lineTo(px(x), py(y));
          curX = x;
          curY = y;
          lastCtrlX = curX;
          lastCtrlY = curY;
        }
        lastCmd = cmd;
        break;

      case 'H':
      case 'h':
        final isRel = cmd == 'h';
        ensurePath();
        while (hasNumber()) {
          final x = nextNumber() + (isRel ? curX : 0.0);
          curPath!.lineTo(px(x), py(curY));
          curX = x;
          lastCtrlX = curX;
          lastCtrlY = curY;
        }
        lastCmd = cmd;
        break;

      case 'V':
      case 'v':
        final isRel = cmd == 'v';
        ensurePath();
        while (hasNumber()) {
          final y = nextNumber() + (isRel ? curY : 0.0);
          curPath!.lineTo(px(curX), py(y));
          curY = y;
          lastCtrlX = curX;
          lastCtrlY = curY;
        }
        lastCmd = cmd;
        break;

      case 'Q':
      case 'q':
        final isRel = cmd == 'q';
        ensurePath();
        while (hasNumber()) {
          final cx = nextNumber() + (isRel ? curX : 0.0);
          final cy = nextNumber() + (isRel ? curY : 0.0);
          final x = nextNumber() + (isRel ? curX : 0.0);
          final y = nextNumber() + (isRel ? curY : 0.0);
          curPath!.quadraticBezierTo(px(cx), py(cy), px(x), py(y));
          lastCtrlX = cx;
          lastCtrlY = cy;
          curX = x;
          curY = y;
        }
        lastCmd = cmd;
        break;

      case 'T':
      case 't':
        final isRel = cmd == 't';
        ensurePath();
        while (hasNumber()) {
          final cx = (lastCmd == 'Q' ||
                  lastCmd == 'q' ||
                  lastCmd == 'T' ||
                  lastCmd == 't')
              ? 2 * curX - lastCtrlX
              : curX;
          final cy = (lastCmd == 'Q' ||
                  lastCmd == 'q' ||
                  lastCmd == 'T' ||
                  lastCmd == 't')
              ? 2 * curY - lastCtrlY
              : curY;
          final x = nextNumber() + (isRel ? curX : 0.0);
          final y = nextNumber() + (isRel ? curY : 0.0);
          curPath!.quadraticBezierTo(px(cx), py(cy), px(x), py(y));
          lastCtrlX = cx;
          lastCtrlY = cy;
          curX = x;
          curY = y;
          lastCmd = cmd;
        }
        break;

      case 'C':
      case 'c':
        final isRel = cmd == 'c';
        ensurePath();
        while (hasNumber()) {
          final x1 = nextNumber() + (isRel ? curX : 0.0);
          final y1 = nextNumber() + (isRel ? curY : 0.0);
          final x2 = nextNumber() + (isRel ? curX : 0.0);
          final y2 = nextNumber() + (isRel ? curY : 0.0);
          final x = nextNumber() + (isRel ? curX : 0.0);
          final y = nextNumber() + (isRel ? curY : 0.0);
          curPath!.cubicTo(px(x1), py(y1), px(x2), py(y2), px(x), py(y));
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
        }
        lastCmd = cmd;
        break;

      case 'S':
      case 's':
        final isRel = cmd == 's';
        ensurePath();
        while (hasNumber()) {
          final x1 = (lastCmd == 'C' ||
                  lastCmd == 'c' ||
                  lastCmd == 'S' ||
                  lastCmd == 's')
              ? 2 * curX - lastCtrlX
              : curX;
          final y1 = (lastCmd == 'C' ||
                  lastCmd == 'c' ||
                  lastCmd == 'S' ||
                  lastCmd == 's')
              ? 2 * curY - lastCtrlY
              : curY;
          final x2 = nextNumber() + (isRel ? curX : 0.0);
          final y2 = nextNumber() + (isRel ? curY : 0.0);
          final x = nextNumber() + (isRel ? curX : 0.0);
          final y = nextNumber() + (isRel ? curY : 0.0);
          curPath!.cubicTo(px(x1), py(y1), px(x2), py(y2), px(x), py(y));
          lastCtrlX = x2;
          lastCtrlY = y2;
          curX = x;
          curY = y;
          lastCmd = cmd;
        }
        break;

      default:
        while (hasNumber()) {
          nextNumber();
        }
        lastCmd = cmd;
        break;
    }
  }

  flushPath();
  return result;
}
