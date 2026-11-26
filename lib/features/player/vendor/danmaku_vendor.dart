import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:xremby/features/player/data/models/danmaku_isolate_models.dart';

enum DanmakuItemType { scroll, top, bottom }

class DanmakuItem {
  DanmakuItem(
    String rawText, {
    this.time = 0,
    this.color = Colors.white,
    this.type = DanmakuItemType.scroll,
    this.count = 1,
  }) : text = rawText.replaceAll(RegExp(r'\s+x\s*\d+$'), '').trim();

  final String text;
  final int time; // milliseconds
  final Color color;
  final DanmakuItemType type;
  int count;
  int id = 0; // [新增] 用于跨 Isolate 追踪

  // Runtime properties
  double x = 0;
  double y = 0;

  double width = 0;
  bool measured = false;
  TextPainter? cachedPainter;
  // [性能优化] TextPainter 对象池，避免海量弹幕导致重复创建与触发频繁 GC
  static final List<TextPainter> _painterPool = [];

  void dispose() {
    if (cachedPainter != null) {
      if (_painterPool.length < 150) {
        // 清除状态后入池复用
        cachedPainter!.text = null;
        _painterPool.add(cachedPainter!);
      } else {
        cachedPainter!.dispose();
      }
      cachedPainter = null;
    }
  }
}

class DanmakuOption {
  DanmakuOption({
    this.fontSize = 16,
    this.area = 1.0,
    this.opacity = 1.0,
    this.hideTop = false,
    this.hideBottom = false,
    this.hideScroll = false,
    this.speed = 1.0,
    this.topMargin = 0.1,
    this.bottomMargin = 0.1,
    this.showOutline = true, // [新增]
    this.showColor = true,   // [新增]
    this.delay = 0.0,        // [新增] 单位秒
    this.maxCount = 80,      // [新增] 最大同屏数
    this.lineSpacing = 1.35, // [新增] 行间距倍数
  });
  double fontSize;
  double area; // 0.0 - 1.0
  double opacity;
  bool hideTop;
  bool hideBottom;
  bool hideScroll;
  double speed;
  double topMargin;
  double bottomMargin;
  bool showOutline;
  bool showColor;
  double delay;
  int maxCount;
  double lineSpacing;
}

class DanmakuController {
  final List<DanmakuItem> _activeBullets = [];

  // 按照时间排序的待发射弹幕
  final SplayTreeMap<int, List<DanmakuItem>> _timeline = SplayTreeMap<int, List<DanmakuItem>>(
    (a, b) => a.compareTo(b),
  );

  int _currentTime = 0;
  bool _isPlaying = false;
  double playbackRate = 1.0; // [新增] 播放倍速
  VoidCallback? _requestRepaint;

  void resume() {
    _isPlaying = true;
    // [修复] 不再每次 resume 都强制 seek，否则会导致正常暂停/恢复时屏幕弹幕全被清掉并重新刷出
  }

  void pause() {
    _isPlaying = false;
  }

  void addItems(List<DanmakuItem> items) {
    for (final item in items) {
      _timeline.putIfAbsent(item.time, () => []).add(item);
    }
  }

  void clear() {
    for (final item in _activeBullets) {
      item.dispose();
    }
    _activeBullets.clear();

    // Dispose items in timeline as well
    for (final list in _timeline.values) {
      for (final item in list) {
        item.dispose();
      }
    }
    _timeline.clear();
    _requestRepaint?.call();
  }

  void dispose() {
    for (final item in _activeBullets) {
      item.dispose();
    }
    _activeBullets.clear();

    for (final list in _timeline.values) {
      for (final item in list) {
        item.dispose();
      }
    }
    _timeline.clear();
  }

  void clearScreen() {
    for (final item in _activeBullets) {
      item.dispose();
    }
    _activeBullets.clear();
    _requestRepaint?.call();
  }

  void seek(int time) {
    _currentTime = time - 15000;
    if (_currentTime < 0) _currentTime = 0;
    clearScreen();
  }

  void updateTime(int newTime, {int maxCount = 80}) {
    int start = _currentTime;

    bool isSeek = false;
    // [优化] 只有当跳转跨度较大（>3秒），或向后跳转跨度大于1.2秒时，才认为是 Seek 并清除屏幕
    // 这能防止播放器在同步进度时发生几十毫秒的 jitter 导致弹幕突然全部清空
    if (newTime - _currentTime > 3000 || newTime < _currentTime - 1200) {
      isSeek = true;
      // Seek detected
      for (final item in _activeBullets) {
        item.dispose();
      }
      _activeBullets.clear();
      // [优化] 跳转后重置 measured 状态，防止复用问题
      for (final list in _timeline.values) {
        for (final item in list) {
          item.measured = false;
        }
      }

      // [修复] 补全过去15秒的弹幕，防止跳转后屏幕空白
      start = newTime - 15000;
      if (start < 0) start = 0;
    }

    // 如果暂停中且不是跳转，仅同步时间
    // (如果是跳转，必须放行本次刷新把 15s 内的弹幕加到底池里，等播放恢复就能无缝衔接)
    if (!_isPlaying && !isSeek) {
      _currentTime = newTime;
      return;
    }

    final end = newTime;

    try {
      if (end >= start) {
        // 使用 keys 迭代查找范围 [start, end]
        final keysInRange = _timeline.keys
            .skipWhile((k) => k < start)
            .takeWhile((k) => k <= end);

        final List<DanmakuItem> newCandidates = [];
        for (final key in keysInRange) {
          final list = _timeline[key];
          if (list != null) {
            for (final item in list) {
              // 防 jitter 重复生成
              if (!_activeBullets.contains(item)) {
                item.measured = false;
                newCandidates.add(item);
              }
            }
          }
        }

        if (newCandidates.isNotEmpty) {
          // [优化] 分流过多的新弹幕，优先保留心形标记 ♡ ❤️ ❤
          bool hasHeart(String text) =>
              text.contains('♡') || text.contains('❤️') || text.contains('❤');

          if (_activeBullets.length + newCandidates.length > maxCount) {
            int maxAdd = maxCount - _activeBullets.length;
            if (maxAdd < 0) maxAdd = 0;

            if (newCandidates.length > maxAdd) {
              newCandidates.sort((a, b) {
                final aHeart = hasHeart(a.text) ? 1 : 0;
                final bHeart = hasHeart(b.text) ? 1 : 0;
                return bHeart.compareTo(aHeart); // 有心形的排前面
              });
              newCandidates.length = maxAdd; // 截留前 maxAdd 条
            }
          }
          _activeBullets.addAll(newCandidates);
        }
      }
    } catch (e) {
      // ignore
    }

    _currentTime = newTime;
  }
}

typedef DanmakuControllerCallback = void Function(DanmakuController controller);

class DanmakuView extends StatefulWidget {
  const DanmakuView({
    super.key, 
    this.controller,
    this.snapshotNotifier,
    this.activeItems,
    this.createdController, 
    this.option,
  });

  final DanmakuController? controller;
  final ValueNotifier<DanmakuFrameSnapshot?>? snapshotNotifier; // [优化] 解耦 Coordinator
  final Map<int, DanmakuItem>? activeItems;      // [新增] 活跃项映射表
  final DanmakuControllerCallback? createdController;
  final DanmakuOption? option;

  @override
  State<DanmakuView> createState() => _DanmakuViewState();
}

class _DanmakuViewState extends State<DanmakuView>
    with SingleTickerProviderStateMixin {
  
  late final DanmakuController _localController;
  bool _isExternalController = false;

  late Ticker _ticker;
  int _lastTimestamp = 0;

  // [性能优化] 使用 ValueNotifier 替代 setState，避免 widget tree 重建
  final ValueNotifier<int> _repaintNotifier = ValueNotifier<int>(0);

  // [性能优化] 帧计数器，用于实现 30fps 更新
  int _frameCount = 0;

  // 轨道管理
  final Map<int, DanmakuItem> _trackLastItems = {};

  @override
  void initState() {
    super.initState();
    
    if (widget.controller != null) {
      _localController = widget.controller!;
      _isExternalController = true;
    } else {
      _localController = DanmakuController();
    }

    widget.createdController?.call(_localController);
    
    // [性能优化] 清空时仅触发重绘，不重建 widget
    _localController._requestRepaint = () {
      if (mounted) _repaintNotifier.value++;
    };

    // [新增] 监听 Isolate 帧数据
    widget.snapshotNotifier?.addListener(_onIsolateFrame);

    _ticker = createTicker(_onTick)..start();
  }

  void _onIsolateFrame() {
    if (mounted) _repaintNotifier.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaintNotifier.dispose();
    widget.snapshotNotifier?.removeListener(_onIsolateFrame);
    
    // 如果是外部控制器，仅清除重绘回调，不销毁控制器数据
    _localController._requestRepaint = null;
    if (!_isExternalController) {
      _localController.dispose();
    }
    
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (!_localController._isPlaying) {
      _lastTimestamp = elapsed.inMilliseconds;
      return;
    }

    // [性能优化] 每2帧更新一次 (约30fps)，减少50%的计算和渲染开销
    _frameCount++;
    if (_frameCount % 2 != 0) return;

    final int now = elapsed.inMilliseconds;
    final double dt = (now - _lastTimestamp) / 16.66;
    _lastTimestamp = now;

    if (dt > 10) return;

    // [性能优化] 直接更新位置，然后通过 ValueNotifier 触发重绘
    // 不使用 setState，避免整个 widget tree 重建
    _updateBullets(dt);
    _repaintNotifier.value++;
  }

  void _updateBullets(double dt) {
    if (context.size == null) return;
    final Size size = context.size!;

    final option = widget.option ?? DanmakuOption();
    // [优化] 整体弹幕速度调慢 5% (0.95x)
    final double speed =
        2.0 * option.speed * dt * _localController.playbackRate * 0.95;

    // [性能优化] 限制每帧最多测量 8 条新弹幕，多余的留到下一帧计算。防止文本激增时瞬间卡死 UI 线程
    int measuredThisFrame = 0;

    // 更新位置
    _localController._activeBullets.removeWhere((item) {
      bool shouldRemove = false;
      if ((item.type == DanmakuItemType.scroll && option.hideScroll) ||
          (item.type == DanmakuItemType.top && option.hideTop) ||
          (item.type == DanmakuItemType.bottom && option.hideBottom)) {
        shouldRemove = true;
      }

      if (shouldRemove) {
        item.dispose();
        return true;
      }

      if (item.type == DanmakuItemType.scroll) {
        if (!item.measured) {
          // 如果这帧测量的数量已经到了极限，暂缓测量，排队等下帧
          if (measuredThisFrame >= 8) {
            return false;
          }

          // 测量
          if (item.cachedPainter == null) {
            measuredThisFrame++;

            final textStyle = TextStyle(
              fontSize: option.fontSize,
              color: option.showColor ? item.color : Colors.white,
              fontWeight: FontWeight.bold,
              shadows: option.showOutline
                  ? const [
                      Shadow(offset: Offset(0.5, 0.5), blurRadius: 2),
                      Shadow(offset: Offset(1.0, 1.0)),
                      Shadow(offset: Offset(-0.5, -0.5)),
                    ]
                  : null,
            );
            final textSpan = TextSpan(text: item.text, style: textStyle);

            if (DanmakuItem._painterPool.isNotEmpty) {
              item.cachedPainter = DanmakuItem._painterPool.removeLast()
                ..text = textSpan
                ..textDirection = TextDirection.ltr;
            } else {
              item.cachedPainter = TextPainter(
                text: textSpan,
                textDirection: TextDirection.ltr,
              );
            }

            item.cachedPainter!.layout();
            item.width = item.cachedPainter!.width;
          }

          // 轨道分配
          final double lineHeight = option.fontSize * option.lineSpacing;
          final double topOffset = size.height * option.topMargin;
          final double bottomOffset = size.height * option.bottomMargin;
          final double effectiveHeight = size.height - topOffset - bottomOffset;
          final double availableHeight = effectiveHeight * option.area;

          final int maxTracks = (availableHeight / lineHeight).floor();

          if (maxTracks > 0) {
            int bestTrack = -1;
            double maxGap = -1;

            // [优化] 寻找最安全的轨道（右边距最大的轨道）
            // 基础阈值从 20 像素提高到 2.5 倍字号，确保在各种播放速率下都不会追尾
            final double safeGap = option.fontSize * 2.5;

            for (int i = 0; i < maxTracks; i++) {
              final lastItem = _trackLastItems[i];
              
              // 轨道确实空闲的条件：
              // 1. 从没用过
              // 2. 最后的弹幕已彻底移出屏幕或者其右边缘已经进入屏幕且留足了 safeGap
              if (lastItem == null ||
                  !_localController._activeBullets.contains(lastItem)) {
                bestTrack = i;
                break; // 发现纯空轨道直接占领
              }

              final double currentGap = size.width - (lastItem.x + lastItem.width);
              if (currentGap > safeGap) {
                if (currentGap > maxGap) {
                  maxGap = currentGap;
                  bestTrack = i;
                }
              }
            }

            if (bestTrack != -1) {
              item.measured = true;

              // [修复] 对于补全的弹幕（已发生的时间），计算它们流逝后应在的位置
              final int ageMs = _localController._currentTime - item.time;
              double distance = 0;
              if (ageMs > 0) {
                final speedPerMs =
                    (2.0 *
                        option.speed *
                        _localController.playbackRate *
                        0.95) /
                    16.66;
                distance = ageMs * speedPerMs;
              }

              item.x = size.width - distance;
              item.y = topOffset + (bestTrack * lineHeight) + 2;
              _trackLastItems[bestTrack] = item;
            } else {
              // 排队失败，等待，如果是补全弹幕或已过时则不显示，防止突然在屏幕中间刷出来造成突兀感
              if (_localController._currentTime - item.time > 1000) {
                item.dispose();
                return true;
              }
              return false;
            }
          } else {
            // 无空间，移除
            item.dispose();
            return true;
          }
        }

        if (item.measured) {
          item.x -= speed;
          if (item.x + item.width < 0) {
            item.dispose();
            return true;
          }
        }
        return false;
      }
      return false;
    });
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: ValueListenableBuilder<int>(
        valueListenable: _repaintNotifier,
        builder: (context, _, _) => CustomPaint(
          painter: _DanmakuPainter(
            bullets: _localController._activeBullets,
            snapshot: widget.snapshotNotifier?.value,
            activeItems: widget.activeItems,
            option: widget.option ?? DanmakuOption(),
          ),
          isComplex: true,
          willChange: true,
          size: Size.infinite,
        ),
      ),
    ),
  );
}

class _DanmakuPainter extends CustomPainter {
  _DanmakuPainter({
    required this.bullets, 
    this.snapshot, 
    this.activeItems,
    required this.option,
  });

  final List<DanmakuItem> bullets;
  final DanmakuFrameSnapshot? snapshot;
  final Map<int, DanmakuItem>? activeItems;
  final DanmakuOption option;

  @override
  void paint(Canvas canvas, Size size) {
    // 方案 A: 传统的本地控制器渲染
    if (snapshot == null) {
      for (final item in bullets) {
        if (item.type == DanmakuItemType.scroll &&
            item.measured &&
            item.cachedPainter != null) {
          item.cachedPainter!.paint(canvas, Offset(item.x, item.y));
        }
      }
      return;
    }

    // 方案 B: Isolate 帧快照渲染 (追求极致稳定)
    for (final cmd in snapshot!.commands) {
      final item = activeItems?[cmd.id];
      if (item != null && item.cachedPainter != null) {
        item.cachedPainter!.paint(canvas, Offset(cmd.x, cmd.y));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DanmakuPainter oldDelegate) => true;
}
