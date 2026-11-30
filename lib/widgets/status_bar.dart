import 'dart:collection';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:edumfa_authenticator/utils/riverpod_providers.dart';
import 'package:edumfa_authenticator/utils/utils.dart';

class StatusBar extends ConsumerStatefulWidget {
  final Widget child;
  const StatusBar({super.key, required this.child});

  @override
  ConsumerState<StatusBar> createState() => _StatusBarState();
}

class _StatusBarState extends ConsumerState<StatusBar> {
  (String, String?)? previousStatusMessage;
  (String, String?)? currentStatusMessage;
  Queue<(String, String?)> statusbarQueue = Queue();

  OverlayEntry? statusbarOverlay;
  ScaffoldFeatureController? snackbarController;

  @override
  Widget build(BuildContext context) {
    final newStatusMessage = ref.watch(statusMessageProvider);
    _addToQueueIfNotInQueue(newStatusMessage);
    return widget.child;
  }

  @override
  void dispose() {
    _removeStatusbarOverlay();
    super.dispose();
  }

  void _removeStatusbarOverlay() {
    final entry = statusbarOverlay;
    statusbarOverlay = null;
    entry?.remove();
    entry?.dispose();
  }

  void _addToQueueIfNotInQueue((String, String?)? statusMessage) {
    if (statusMessage == null) return;
    if (!statusbarQueue.contains(statusMessage) && currentStatusMessage != statusMessage) {
      statusbarQueue.add(statusMessage);
    }
    _tryPop();
  }

  void _tryPop() {
    if (currentStatusMessage == null && statusbarQueue.isNotEmpty) {
      currentStatusMessage = statusbarQueue.removeFirst();
      _showStatusbarOverlay(currentStatusMessage!);
    }
  }

  void _showStatusbarOverlay((String, String?) statusMessage) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (context) => StatusBarOverlayEntry(
          onDismissed: (_) {
            if (!mounted || statusbarOverlay != entry) return;

            _removeStatusbarOverlay();
            currentStatusMessage = null;
            ref.read(statusMessageProvider.notifier).state = null;
            _tryPop();
          },
          statusText: statusMessage.$1,
          statusSubText: statusMessage.$2,
        ),
      );
      Overlay.of(context).insert(entry);
      statusbarOverlay = entry;
    });
  }
}

class StatusBarOverlayEntry extends StatefulWidget {
  final String statusText;
  final String? statusSubText;
  final Function(DismissDirection) onDismissed;

  const StatusBarOverlayEntry({super.key, required this.statusText, required this.onDismissed, this.statusSubText});

  @override
  State<StatusBarOverlayEntry> createState() => _StatusBarOverlayEntryState();
}

class _StatusBarOverlayEntryState extends State<StatusBarOverlayEntry> with SingleTickerProviderStateMixin {
  bool isFirstFrame = true;
  static const double margin = 10;
  static const double padding = 10;
  static const Duration showDuration = Duration(seconds: 5);
  late AnimationController autoDismissAnimationController;
  late final CurvedAnimation _autoDismissCurve;
  late Animation autoDismissAnimation;
  late Function(DismissDirection) onDismissed;

  @override
  void initState() {
    autoDismissAnimationController = AnimationController(vsync: this, duration: showDuration);
    _autoDismissCurve = CurvedAnimation(parent: autoDismissAnimationController, curve: Curves.easeOut);
    autoDismissAnimation = Tween<double>(begin: 1, end: 0).animate(_autoDismissCurve)
      ..addListener(() {
        setState(() {});
      });
    autoDismissAnimation.addListener(() {
      if (mounted) {
        setState(() {});
        if (autoDismissAnimation.isCompleted) {
          onDismissed(DismissDirection.endToStart);
        }
      }
    });

    onDismissed = (DismissDirection direction) {
      autoDismissAnimationController.stop();
      widget.onDismissed(direction);
    };

    super.initState();
  }

  @override
  void dispose() {
    _autoDismissCurve.dispose();
    autoDismissAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isFirstFrame) {
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        if (mounted) {
          setState(() {
            isFirstFrame = false;
          });
        }
      });
    }

    final maxWidth = MediaQuery.of(context).size.width - margin * 2 - padding * 2;
    final statusTextStyle = TextTheme.of(context).titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold) ?? const TextStyle();
    final statusSubTextStyle = TextTheme.of(context).bodySmall?.copyWith(color: Colors.white) ?? const TextStyle();
    final statusTextHeight = textSizeOf(widget.statusText, statusTextStyle, maxWidth: maxWidth).height;
    final statusSubTextHeight = widget.statusSubText != null ? textSizeOf(widget.statusSubText!, statusSubTextStyle, maxWidth: maxWidth).height : 0;
    return AnimatedPositioned(
      onEnd: () {
        if (mounted) {
          setState(() {
            autoDismissAnimationController.forward();
          });
        }
      },
      top: isFirstFrame ? -statusTextHeight - statusSubTextHeight - 100 : 0,
      left: margin,
      right: margin,
      curve: Curves.easeOut,
      duration: const Duration(milliseconds: 250),
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: () {
            if (mounted) {
              if (autoDismissAnimationController.isAnimating) {
                autoDismissAnimationController.stop();
              } else {
                autoDismissAnimationController.forward();
              }
            }
          },
          child: Dismissible(
            direction: DismissDirection.up,
            onDismissed: (direction) {
              if (mounted) {
                onDismissed(direction);
              }
            },
            key: const Key('statusbarOverlay'),
            child: SafeArea(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(padding),
                      color: ColorScheme.of(context).errorContainer,
                    ),
                    padding: const EdgeInsets.all(padding),
                    child: SizedBox(
                      width: maxWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            widget.statusText,
                            style: statusTextStyle,
                            textAlign: TextAlign.center,
                          ),
                          if (widget.statusSubText != null)
                            Text(
                              widget.statusSubText!,
                              style: statusSubTextStyle,
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: padding / 3 * 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1.5),
                          color: ColorScheme.of(context).error,
                        ),
                        height: 3,
                        width: autoDismissAnimation.value * (maxWidth + padding / 3 * 2),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
