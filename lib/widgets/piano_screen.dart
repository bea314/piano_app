import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/piano_audio.dart';
import '../models/piano_controller.dart';
import '../theme/piano_theme.dart';
import 'piano_computer_keyboard.dart';
import 'piano_keyboard.dart';
import 'piano_keyboard_layout.dart';

/// Shared shell: chrome bar + a single keyboard (all platforms).
class PianoScreen extends ConsumerStatefulWidget {
  const PianoScreen({super.key});

  @override
  ConsumerState<PianoScreen> createState() => _PianoScreenState();
}

class _PianoScreenState extends ConsumerState<PianoScreen> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'piano');
  final Set<LogicalKeyboardKey> _keysHeld = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final controller = ref.read(pianoControllerProvider.notifier);
    final start = ref.read(pianoControllerProvider).startWhiteIndex;

    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        controller.setStartWhiteIndex(start - 1);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        controller.setStartWhiteIndex(start + 1);
        return KeyEventResult.handled;
      }
      if (_keysHeld.contains(event.logicalKey)) {
        return KeyEventResult.handled;
      }
      final midi = PianoComputerKeyboard.midiForKey(
        event.logicalKey,
        start,
      );
      if (midi != null) {
        _keysHeld.add(event.logicalKey);
        controller.noteOn(midi);
        return KeyEventResult.handled;
      }
    } else if (event is KeyUpEvent) {
      _keysHeld.remove(event.logicalKey);
      final midi = PianoComputerKeyboard.midiForKey(
        event.logicalKey,
        start,
      );
      if (midi != null) {
        controller.noteOff(midi);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pianoControllerProvider);
    final controller = ref.read(pianoControllerProvider.notifier);

    return Scaffold(
      backgroundColor: PianoTheme.background,
      body: SafeArea(
        child: Focus(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _onKeyEvent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ChromeBar(
                portraitRotationEnabled: state.portraitRotationEnabled,
                showLabels: state.showLabels,
                onToggleRotation: controller.togglePortraitRotation,
                onToggleLabels: controller.toggleLabels,
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final rotate = PianoKeyboardLayout.shouldRotateKeyboard(
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                      portraitRotationEnabled: state.portraitRotationEnabled,
                    );

                    if (rotate) {
                      // Lay out as landscape-along-height, then rotate 90° CW
                      // so keys span the phone's long edge with no overflow.
                      final childWidth = constraints.maxHeight;
                      final childHeight = constraints.maxWidth;
                      return Center(
                        child: RotatedBox(
                          quarterTurns: 1,
                          child: SizedBox(
                            width: childWidth,
                            height: childHeight,
                            child: PianoKeyboard(
                              maxWidth: childWidth,
                              maxHeight: childHeight,
                              startWhiteIndex: state.startWhiteIndex,
                              onStartWhiteIndexChanged:
                                  controller.setStartWhiteIndex,
                              showLabels: state.showLabels,
                              activeMidis: state.pressedKeys,
                              onKeyDown: controller.noteOn,
                              onKeyUp: controller.noteOff,
                            ),
                          ),
                        ),
                      );
                    }

                    return SizedBox.expand(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: PianoKeyboard(
                          maxWidth: constraints.maxWidth,
                          maxHeight: constraints.maxHeight,
                          startWhiteIndex: state.startWhiteIndex,
                          onStartWhiteIndexChanged:
                              controller.setStartWhiteIndex,
                          showLabels: state.showLabels,
                          activeMidis: state.pressedKeys,
                          onKeyDown: controller.noteOn,
                          onKeyUp: controller.noteOff,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChromeBar extends StatelessWidget {
  final bool portraitRotationEnabled;
  final bool showLabels;
  final VoidCallback onToggleRotation;
  final VoidCallback onToggleLabels;

  const _ChromeBar({
    required this.portraitRotationEnabled,
    required this.showLabels,
    required this.onToggleRotation,
    required this.onToggleLabels,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: PianoTheme.chrome,
      child: SizedBox(
        height: 40,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const SizedBox(width: 8),
              Text(
                'PIANO',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: const Color(0xFFF3F4F6),
                    ),
              ),
              const SizedBox(width: 8),
              Text(
                'by EU DE',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              if (kDebugMode) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    pianoAudioBackendLabel,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                        ),
                  ),
                ),
              ],
              const Spacer(),
              IconButton(
                tooltip: portraitRotationEnabled
                    ? 'Portrait rotation on'
                    : 'Portrait rotation off',
                onPressed: onToggleRotation,
                icon: Icon(
                  portraitRotationEnabled
                      ? Icons.screen_rotation
                      : Icons.screen_lock_portrait,
                  color: portraitRotationEnabled
                      ? PianoTheme.accent
                      : const Color(0xFFD1D5DB),
                ),
              ),
              IconButton(
                tooltip: showLabels ? 'Hide labels' : 'Show labels',
                onPressed: onToggleLabels,
                icon: Icon(
                  showLabels ? Icons.label : Icons.label_off_outlined,
                  color: const Color(0xFFD1D5DB),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
