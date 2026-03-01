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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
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

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Container(
          color: Colors.transparent,
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Column(
              children: [
                // Upper spacer -- positions bar at ~30% from top
                const Spacer(flex: 3),

                // ===== The Capture Bar =====
                GestureDetector(
                  onTap: () {},
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.only(left: 20, right: 6),
                    decoration: BoxDecoration(
                      color: _showSuccess
                          ? AppColors.sageSoft
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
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
                              : Colors.black.withValues(alpha: 0.08),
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
                    child: Row(
                      children: [
                        // Animated dot indicator
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: _showSuccess ? 18 : 7,
                          height: _showSuccess ? 18 : 7,
                          decoration: BoxDecoration(
                            color: _showSuccess
                                ? AppColors.sage
                                : AppColors.sage,
                            shape: BoxShape.circle,
                          ),
                          child: _showSuccess
                              ? const Icon(Icons.check_rounded,
                                  color: Colors.white, size: 12)
                              : null,
                        ),
                        const SizedBox(width: 14),
                        // Text field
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
                              : TextField(
                                  controller: _controller,
                                  focusNode: _focusNode,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _submit(),
                                  maxLines: null,
                                  minLines: 1,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w400,
                                    height: 1.4,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: '#tag or just type...',
                                    hintStyle: TextStyle(
                                      color: AppColors.textTertiary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w300,
                                    ),
                                    border: InputBorder.none,
                                    filled: false,
                                    contentPadding:
                                        EdgeInsets.symmetric(vertical: 15),
                                  ),
                                ),
                        ),
                        // Submit button
                        if (!_showSuccess)
                          _isSending
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: AppColors.sage,
                                    ),
                                  ),
                                )
                              : IconButton(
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
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),
                // Hint
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _showSuccess ? 0 : 1,
                  child: Column(
                    children: [
                      Text(
                        '#topic to set tag  \u00b7  Return to save',
                        style: TextStyle(
                          color: AppColors.textPrimary.withValues(alpha: 0.3),
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),

                // Lower spacer
                const Spacer(flex: 5),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
