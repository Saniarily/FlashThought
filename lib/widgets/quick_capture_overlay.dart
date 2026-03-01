import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/thought_provider.dart';
import '../theme.dart';

class QuickCaptureOverlay extends StatefulWidget {
  const QuickCaptureOverlay({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: const Color(0xFF2D2D2D).withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, anim1, anim2) {
        return const QuickCaptureOverlay();
      },
      transitionBuilder: (context, anim1, anim2, child) {
        final curve =
            CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.03),
              end: Offset.zero,
            ).animate(curve),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<QuickCaptureOverlay> createState() => _QuickCaptureOverlayState();
}

class _QuickCaptureOverlayState extends State<QuickCaptureOverlay>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _isSending = false;
  bool _showSuccess = false;

  @override
  void initState() {
    super.initState();
    // Auto-focus with a slight delay to ensure the dialog is fully rendered
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _isSending = true);
    HapticFeedback.mediumImpact();

    final provider = context.read<ThoughtProvider>();
    await provider.captureThought(text);

    if (mounted) {
      // Brief success flash before closing
      setState(() {
        _isSending = false;
        _showSuccess = true;
      });

      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.of(context).pop();
        final status = provider.lastCaptureStatus;
        if (status != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded,
                      color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              duration: const Duration(seconds: 2),
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final keyboardOpen = bottomInset > 50;

    // When keyboard is open, position the card just above the keyboard
    // with some breathing room. When keyboard is closed, center it.
    // This keeps the input box visible and accessible at all times.
    final topOffset = keyboardOpen
        ? (screenHeight - bottomInset) * 0.35
        : screenHeight * 0.30;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false, // We handle keyboard inset manually
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        behavior: HitTestBehavior.opaque,
        child: Stack(
          children: [
            // ===== The Capture Card =====
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              top: topOffset,
              left: 24,
              right: 24,
              child: GestureDetector(
                onTap: () {}, // Prevent dismiss when tapping the card
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.only(left: 20, right: 6, top: 4, bottom: 4),
                  decoration: BoxDecoration(
                    color: _showSuccess ? AppColors.sageSoft : AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _showSuccess
                          ? AppColors.sage.withValues(alpha: 0.3)
                          : AppColors.border,
                      width: _showSuccess ? 1.0 : 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _showSuccess
                            ? AppColors.sage.withValues(alpha: 0.1)
                            : Colors.black.withValues(alpha: 0.12),
                        blurRadius: 40,
                        spreadRadius: 0,
                        offset: const Offset(0, 12),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Animated dot indicator
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: _showSuccess ? 18 : 7,
                              height: _showSuccess ? 18 : 7,
                              decoration: BoxDecoration(
                                color: AppColors.sage,
                                shape: BoxShape.circle,
                              ),
                              child: _showSuccess
                                  ? const Icon(Icons.check_rounded,
                                      color: Colors.white, size: 12)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Text field — multiline support
                          Expanded(
                            child: _showSuccess
                                ? const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 15),
                                    child: Text(
                                      'Captured',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: AppColors.sage,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  )
                                : ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: keyboardOpen
                                          ? (screenHeight - bottomInset - topOffset - 120).clamp(80.0, 200.0)
                                          : 200,
                                    ),
                                    child: TextField(
                                      controller: _controller,
                                      focusNode: _focusNode,
                                      autofocus: true,
                                      // Use newline action so Enter key creates a new line
                                      textInputAction: TextInputAction.newline,
                                      keyboardType: TextInputType.multiline,
                                      maxLines: null,
                                      minLines: 1,
                                      // Enable text selection toolbar (copy/paste/select all)
                                      enableInteractiveSelection: true,
                                      contextMenuBuilder: (context, editableTextState) {
                                        return AdaptiveTextSelectionToolbar.editableText(
                                          editableTextState: editableTextState,
                                        );
                                      },
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w400,
                                        height: 1.5,
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: '#tag content, or just type...',
                                        hintStyle: TextStyle(
                                          color: AppColors.textTertiary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w300,
                                        ),
                                        border: InputBorder.none,
                                        filled: false,
                                        contentPadding:
                                            EdgeInsets.symmetric(vertical: 12),
                                      ),
                                    ),
                                  ),
                          ),
                          // Submit button
                          if (!_showSuccess)
                            _isSending
                                ? const Padding(
                                    padding: EdgeInsets.only(bottom: 8, right: 6),
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.5,
                                        color: AppColors.sage,
                                      ),
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: IconButton(
                                      onPressed: _submit,
                                      icon: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: const BoxDecoration(
                                          color: AppColors.sage,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.arrow_upward_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ===== Hint text below the card =====
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              top: topOffset, // Will be pushed below the card dynamically
              left: 24,
              right: 24,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _showSuccess ? 0 : 0.7,
                child: IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Invisible spacer sized to match the capture card
                      // We use a builder to position the hint below the card
                      _buildHintBelow(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHintBelow() {
    // This widget is placed at the same top offset as the card,
    // so we add a SizedBox to push the hint below the card.
    return Column(
      children: [
        // Approximate card height: padding + textfield min + padding
        const SizedBox(height: 70),
        Text(
          '#topic + space to set tag  \u00b7  Tap arrow to save',
          style: TextStyle(
            color: AppColors.textPrimary.withValues(alpha: 0.3),
            fontSize: 11,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
