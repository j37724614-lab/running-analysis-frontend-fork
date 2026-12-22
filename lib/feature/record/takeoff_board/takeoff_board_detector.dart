import 'dart:typed_data';
import 'dart:ui';

import 'package:frontend/entities/takeoff_board_line.dart';
import 'package:frontend/feature/record/takeoff_board/takeoff_board_search.dart';

/// On-phone port of the pipeline's white take-off board detector
/// (runner-analysis-pipeline `core/longjump/detection.py`: `white_mask`, `red_runway_mask`,
/// `detect_board`), so the camera phone can tell right after its anchors are set whether the
/// analysis will find the board in this framing.
///
/// Same rule, same numbers: the white blob (HSV S < 60, V > 160, opened 3x3) whose 6-px ring is
/// most red (H <= 10 or >= 165, S > 70, V > 50), 150–5000 px in area; no board when that ring is
/// less than half red. The pixel thresholds hold for a 1920-px-wide frame, the size the analysis
/// reads: scale the photo to [kBoardFrameLongSide] first. With the pit anchors' search area and no
/// candidate in it, the same rule runs again on the colour-corrected frame ([grayWorld]).

const int kBoardFrameLongSide = 1920;

class BoardRule {
  const BoardRule({
    this.ringPx = 6,
    this.minArea = 150,
    this.maxArea = 5000,
    this.minRingRed = 0.5,
  });

  final int ringPx;
  final int minArea;
  final int maxArea;
  final double minRingRed;
}

class TakeoffBoardDetection {
  const TakeoffBoardDetection({
    required this.found,
    required this.width,
    required this.height,
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.areaPx,
    this.ringRed,
    this.candidates = const [],
  });

  final bool found;
  final int width;
  final int height;

  /// Bounding box of the board blob in pixels (inclusive), when found.
  final int? left;
  final int? top;
  final int? right;
  final int? bottom;
  final int? areaPx;

  /// Red share of the ring around the best white blob (also set when it was too low).
  final double? ringRed;
  final List<TakeoffBoardCandidate> candidates;
}

class TakeoffBoardCandidate {
  const TakeoffBoardCandidate(this.box, this.line, this.ringRed);

  final Rect box;
  final TakeoffBoardLine line;
  final double ringRed;
}

/// Detects the board in an RGBA frame ([rgba] holds width * height * 4 bytes).
///
/// With a [search] area and no candidate in it, looks again on the colour-corrected frame
/// ([grayWorld]), as the pipeline does (`detect_board_color_corrected`): in dusk shade the board
/// turns light blue and the runway purple, and neither passes the colour rule until corrected.
TakeoffBoardDetection detectTakeoffBoard(
  Uint8List rgba,
  int width,
  int height, {
  BoardRule rule = const BoardRule(),
  TakeoffBoardSearch? search,
}) {
  final asFilmed = _detect(rgba, width, height, rule, search);
  if (search == null || asFilmed.candidates.isNotEmpty) return asFilmed;
  final corrected = _detect(grayWorld(rgba), width, height, rule, search);
  if (corrected.candidates.isEmpty) return asFilmed;
  return TakeoffBoardDetection(
    found: asFilmed.found,
    width: width,
    height: height,
    left: asFilmed.left,
    top: asFilmed.top,
    right: asFilmed.right,
    bottom: asFilmed.bottom,
    areaPx: asFilmed.areaPx,
    ringRed: asFilmed.ringRed,
    candidates: corrected.candidates,
  );
}

/// The frame with its red, green and blue means made equal (the pipeline's `gray_world`): an
/// overall colour cast, such as blue skylight in the shade, is taken out.
Uint8List grayWorld(Uint8List rgba) {
  final n = rgba.length ~/ 4;
  var r = 0.0, g = 0.0, b = 0.0;
  for (var i = 0; i < n; i++) {
    r += rgba[i * 4];
    g += rgba[i * 4 + 1];
    b += rgba[i * 4 + 2];
  }
  if (n == 0) return Uint8List.fromList(rgba);
  final means = [r / n, g / n, b / n];
  final grey = (means[0] + means[1] + means[2]) / 3;
  final gains = [for (final m in means) grey / (m < 1e-6 ? 1e-6 : m)];
  final out = Uint8List(rgba.length);
  for (var i = 0; i < n; i++) {
    for (var c = 0; c < 3; c++) {
      final v = rgba[i * 4 + c] * gains[c];
      out[i * 4 + c] = v >= 255 ? 255 : v.floor();
    }
    out[i * 4 + 3] = rgba[i * 4 + 3];
  }
  return out;
}

TakeoffBoardDetection _detect(
  Uint8List rgba,
  int width,
  int height,
  BoardRule rule,
  TakeoffBoardSearch? search,
) {
  final n = width * height;
  final white = Uint8List(n);
  final red = Uint8List(n);
  for (var i = 0; i < n; i++) {
    final hsv = _opencvHsv(rgba[i * 4], rgba[i * 4 + 1], rgba[i * 4 + 2]);
    final h = hsv >> 16, s = (hsv >> 8) & 0xff, v = hsv & 0xff;
    if (s < 60 && v > 160) white[i] = 1;
    if ((h <= 10 || h >= 165) && s > 70 && v > 50) red[i] = 1;
  }
  final opened = _dilate3(_erode3(white, width, height), width, height);
  final labels = Int32List(n);
  final components = _label8(opened, width, height, labels);

  _Candidate? best;
  final candidates = <TakeoffBoardCandidate>[];
  for (final c in components) {
    if (c.area < rule.minArea || c.area > rule.maxArea) continue;
    final box = Rect.fromLTRB(c.x0 / width, c.y0 / height, (c.x1 + 1) / width, (c.y1 + 1) / height);
    final pitOnLeft = search?.pitIsOnLeft(box);
    if (search != null && pitOnLeft == null) continue;
    final ringRed = _ringRed(labels, red, width, height, c, rule.ringPx);
    if (pitOnLeft != null && ringRed >= rule.minRingRed && c.y0 != c.y1) {
      final line = _fitPitEdge(c, labels, width, height, pitOnLeft);
      candidates.add(TakeoffBoardCandidate(box, line, ringRed));
    }
    final candidate = _Candidate(c, ringRed);
    if (best == null || candidate.beats(best)) best = candidate;
  }
  if (best == null) {
    return TakeoffBoardDetection(found: false, width: width, height: height);
  }
  final c = best.component;
  return TakeoffBoardDetection(
    found: best.ringRed >= rule.minRingRed,
    width: width,
    height: height,
    left: c.x0,
    top: c.y0,
    right: c.x1,
    bottom: c.y1,
    areaPx: c.area,
    ringRed: best.ringRed,
    candidates: List.unmodifiable(candidates..sort((a, b) => b.ringRed.compareTo(a.ringRed))),
  );
}

/// Fits the longitudinal edge from the real component pixels, including on oblique views.
TakeoffBoardLine _fitPitEdge(_Component c, Int32List labels, int w, int h, bool pitOnLeft) {
  final midY = (c.y0 + c.y1) / 2;
  var n = 0;
  var totalX = 0.0;
  var totalY = 0.0;
  var totalXY = 0.0;
  var totalYY = 0.0;
  for (var y = c.y0; y <= c.y1; y++) {
    final start = pitOnLeft ? c.x0 : c.x1;
    final step = pitOnLeft ? 1 : -1;
    for (var x = start; x >= c.x0 && x <= c.x1; x += step) {
      if (labels[y * w + x] != c.label) continue;
      final dy = y - midY;
      n++;
      totalX += x;
      totalY += dy;
      totalXY += x * dy;
      totalYY += dy * dy;
      break;
    }
  }
  final slope = (n * totalXY - totalX * totalY) / (n * totalYY - totalY * totalY);
  Offset point(int y) {
    final x = totalX / n + slope * (y - midY - totalY / n);
    return Offset(x.clamp(c.x0, c.x1) / w, y / h);
  }

  return TakeoffBoardLine(point(c.y0), point(c.y1), isManual: false);
}

/// OpenCV's 8-bit BGR2HSV for one pixel, packed as h << 16 | s << 8 | v (h in 0..179).
int _opencvHsv(int r, int g, int b) {
  final v = r > g ? (r > b ? r : b) : (g > b ? g : b);
  final mn = r < g ? (r < b ? r : b) : (g < b ? g : b);
  final diff = v - mn;
  final s = v == 0 ? 0 : (255 * diff / v).round();
  var h = 0.0;
  if (diff != 0) {
    if (v == r) {
      h = 60.0 * (g - b) / diff;
    } else if (v == g) {
      h = 120.0 + 60.0 * (b - r) / diff;
    } else {
      h = 240.0 + 60.0 * (r - g) / diff;
    }
    if (h < 0) h += 360.0;
  }
  var h8 = (h / 2).round();
  if (h8 >= 180) h8 -= 180;
  return (h8 << 16) | (s << 8) | v;
}

/// 3x3 erosion; outside the frame counts as set (OpenCV's default border for erode).
Uint8List _erode3(Uint8List src, int w, int h) {
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var keep = 1;
      for (var dy = -1; dy <= 1 && keep == 1; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= h) continue;
        for (var dx = -1; dx <= 1; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= w) continue;
          if (src[yy * w + xx] == 0) {
            keep = 0;
            break;
          }
        }
      }
      out[y * w + x] = keep;
    }
  }
  return out;
}

/// 3x3 dilation; outside the frame counts as unset.
Uint8List _dilate3(Uint8List src, int w, int h) {
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (src[y * w + x] == 0) continue;
      for (var dy = -1; dy <= 1; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= h) continue;
        for (var dx = -1; dx <= 1; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= w) continue;
          out[yy * w + xx] = 1;
        }
      }
    }
  }
  return out;
}

class _Component {
  _Component(this.label, this.x0, this.y0, this.x1, this.y1, this.area);
  final int label;
  int x0, y0, x1, y1, area;
}

/// 8-connected components of [mask]; [labels] gets 1-based labels (0 = background), numbered in
/// raster order of each component's first pixel like OpenCV's.
List<_Component> _label8(Uint8List mask, int w, int h, Int32List labels) {
  final components = <_Component>[];
  final stack = <int>[];
  for (var start = 0; start < w * h; start++) {
    if (mask[start] == 0 || labels[start] != 0) continue;
    final label = components.length + 1;
    final c = _Component(label, start % w, start ~/ w, start % w, start ~/ w, 0);
    components.add(c);
    labels[start] = label;
    stack.add(start);
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      final x = p % w, y = p ~/ w;
      c.area++;
      if (x < c.x0) c.x0 = x;
      if (x > c.x1) c.x1 = x;
      if (y < c.y0) c.y0 = y;
      if (y > c.y1) c.y1 = y;
      for (var dy = -1; dy <= 1; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= h) continue;
        for (var dx = -1; dx <= 1; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= w) continue;
          final q = yy * w + xx;
          if (mask[q] != 0 && labels[q] == 0) {
            labels[q] = label;
            stack.add(q);
          }
        }
      }
    }
  }
  return components;
}

/// Red share of the pixels within [ring] px (square) of the blob, inside the window the pipeline
/// uses: bbox grown by [ring] on each side, clipped to the frame.
double _ringRed(Int32List labels, Uint8List red, int w, int h, _Component c, int ring) {
  final x0 = c.x0 - ring < 0 ? 0 : c.x0 - ring;
  final y0 = c.y0 - ring < 0 ? 0 : c.y0 - ring;
  final x1 = c.x1 + ring >= w ? w - 1 : c.x1 + ring;
  final y1 = c.y1 + ring >= h ? h - 1 : c.y1 + ring;
  final ww = x1 - x0 + 1, wh = y1 - y0 + 1;
  // dilate the blob inside the window: horizontal then vertical running max
  final rows = Uint8List(ww * wh);
  for (var y = 0; y < wh; y++) {
    for (var x = 0; x < ww; x++) {
      if (labels[(y0 + y) * w + x0 + x] != c.label) continue;
      final a = x - ring < 0 ? 0 : x - ring;
      final b = x + ring >= ww ? ww - 1 : x + ring;
      for (var k = a; k <= b; k++) {
        rows[y * ww + k] = 1;
      }
    }
  }
  var ringCount = 0, redCount = 0;
  for (var y = 0; y < wh; y++) {
    for (var x = 0; x < ww; x++) {
      var near = false;
      final a = y - ring < 0 ? 0 : y - ring;
      final b = y + ring >= wh ? wh - 1 : y + ring;
      for (var k = a; k <= b && !near; k++) {
        if (rows[k * ww + x] != 0) near = true;
      }
      if (!near) continue;
      final p = (y0 + y) * w + x0 + x;
      if (labels[p] == c.label) continue;
      ringCount++;
      redCount += red[p];
    }
  }
  return ringCount == 0 ? 0.0 : redCount / ringCount;
}

class _Candidate {
  _Candidate(this.component, this.ringRed);
  final _Component component;
  final double ringRed;

  /// The pipeline's order: ring red, then area, then label (higher wins).
  bool beats(_Candidate other) {
    if (ringRed != other.ringRed) return ringRed > other.ringRed;
    if (component.area != other.component.area) return component.area > other.component.area;
    return component.label > other.component.label;
  }
}
