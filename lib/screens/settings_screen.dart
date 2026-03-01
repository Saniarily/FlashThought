import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/thought_provider.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyController = TextEditingController();
  bool _obscureKey = true;
  int _expandedGuide = -1; // -1 = none expanded

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ThoughtProvider>();
      _apiKeyController.text = provider.apiKey;
    });
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ThoughtProvider>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            const Text(
              'Settings',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w300,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),

            const SizedBox(height: 28),

            // === AI Section ===
            _sectionLabel('AI CONFIGURATION'),
            const SizedBox(height: 10),
            _buildAIConfig(provider),

            const SizedBox(height: 20),

            // === AI Suggestions Toggle ===
            _buildSuggestionToggle(provider),

            const SizedBox(height: 28),

            // === Stats ===
            _sectionLabel('OVERVIEW'),
            const SizedBox(height: 10),
            _buildStats(provider),

            const SizedBox(height: 28),

            // === Quick Launch Guides ===
            _sectionLabel('QUICK LAUNCH SETUP'),
            const SizedBox(height: 6),
            Text(
              'Set up one-tap access on your device',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textTertiary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            _buildQuickLaunchGuides(),

            const SizedBox(height: 28),

            // === How It Works ===
            _sectionLabel('HOW IT WORKS'),
            const SizedBox(height: 10),
            _buildHowItWorks(),

            const SizedBox(height: 32),

            // Footer
            Center(
              child: Column(
                children: [
                  Text(
                    'Flash Thought  v1.0.0',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Capture ideas at the speed of thought',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.borderLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // ==================== AI Config ====================
  Widget _buildAIConfig(ThoughtProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: AppColors.sage),
              SizedBox(width: 8),
              Text(
                'Zhipu GLM API Key',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textTertiary,
                height: 1.5,
              ),
              children: [
                const TextSpan(text: 'Powers AI topic analysis & smart merging.\n'),
                const TextSpan(text: 'Get your free key at '),
                TextSpan(
                  text: 'open.bigmodel.cn',
                  style: TextStyle(
                    color: AppColors.sage,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _apiKeyController,
            obscureText: _obscureKey,
            style: const TextStyle(
              fontSize: 13,
              fontFamily: 'monospace',
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Paste API key here',
              hintStyle: const TextStyle(
                fontFamily: 'monospace',
                color: AppColors.textTertiary,
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () =>
                        setState(() => _obscureKey = !_obscureKey),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        _obscureKey
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 16,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      provider.updateApiKey(_apiKeyController.text.trim());
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('API key saved')),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.sage,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Save',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _statusBadge(provider.apiKey.isNotEmpty),
        ],
      ),
    );
  }

  // ==================== AI Suggestion Toggle ====================
  Widget _buildSuggestionToggle(ThoughtProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.lightbulb_outline_rounded,
                    size: 17, color: AppColors.amber),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Action Nudge',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'AI suggests a clear next step after each capture',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 28,
                child: Switch.adaptive(
                  value: provider.suggestionsEnabled,
                  onChanged: (v) => provider.setSuggestionsEnabled(v),
                  activeTrackColor: AppColors.amberSoft,
                  thumbColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.amber;
                    }
                    return null;
                  }),
                ),
              ),
            ],
          ),
          if (provider.suggestionsEnabled) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.amberSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.format_quote_rounded,
                        size: 14, color: AppColors.amber),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.apiKey.isNotEmpty
                          ? 'AI will generate personalized suggestions based on your thought content.'
                          : 'Using built-in suggestions. Add API key above for personalized AI advice.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.amber,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================== Stats ====================
  Widget _buildStats(ThoughtProvider provider) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          _statRow('Thoughts captured', '${provider.totalThoughts}'),
          _divider(),
          _statRow('Topics organized', '${provider.totalDocuments}'),
          _divider(),
          _statRow(
            'Analysis engine',
            provider.apiKey.isNotEmpty ? 'GLM-4-Flash' : 'Local',
          ),
        ],
      ),
    );
  }

  // ==================== Quick Launch Guides ====================
  Widget _buildQuickLaunchGuides() {
    return Column(
      children: [
        _buildGuideCard(
          index: 0,
          icon: Icons.phone_iphone_rounded,
          title: 'iPhone',
          subtitle: 'Back Tap / Shortcut',
          color: AppColors.textPrimary,
          steps: [
            _GuideStep(
              'Open Settings app',
              'Go to Accessibility > Touch > Back Tap',
            ),
            _GuideStep(
              'Choose Double Tap or Triple Tap',
              'Assign to "Open Flash Thought" or a Shortcut that opens the app via URL scheme',
            ),
            _GuideStep(
              'Alternative: Add to Control Center',
              'Long-press the app icon > add shortcut tile for quick access from lock screen',
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildGuideCard(
          index: 1,
          icon: Icons.android_rounded,
          title: 'Android',
          subtitle: 'Quick Tile / Widget / Gesture',
          color: AppColors.sage,
          steps: [
            _GuideStep(
              'Quick Settings Tile',
              'Swipe down notification shade > Edit tiles > Drag "Flash Thought" tile into your panel',
            ),
            _GuideStep(
              'Home Screen Widget',
              'Long-press home screen > Widgets > Flash Thought > Place the 1x1 capture widget',
            ),
            _GuideStep(
              'Gesture Launcher',
              'Some Android phones support double-tap back gesture (Pixel, Samsung). Check Settings > System > Gestures',
            ),
            _GuideStep(
              'Edge Panel (Samsung)',
              'Settings > Display > Edge Panels > Add Flash Thought for swipe-access',
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildGuideCard(
          index: 2,
          icon: Icons.devices_rounded,
          title: 'Universal',
          subtitle: 'Works on any device',
          color: AppColors.amber,
          steps: [
            _GuideStep(
              'URL Scheme',
              'Use flashthought://capture to open directly to the capture box from any automation app',
            ),
            _GuideStep(
              'App Icon',
              'Simply open the app — tap the + button at the center bottom to capture anytime',
            ),
            _GuideStep(
              'Keyboard Shortcut (Tablets)',
              'When a hardware keyboard is connected, Ctrl+N opens the capture box instantly',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGuideCard({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required List<_GuideStep> steps,
  }) {
    final isExpanded = _expandedGuide == index;

    return GestureDetector(
      onTap: () => setState(() {
        _expandedGuide = isExpanded ? -1 : index;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isExpanded ? AppColors.surface : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isExpanded ? color.withValues(alpha: 0.3) : AppColors.borderLight,
            width: isExpanded ? 1 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),

            // Expanded steps
            if (isExpanded) ...[
              const SizedBox(height: 16),
              Container(
                height: 0.5,
                color: AppColors.borderLight,
              ),
              const SizedBox(height: 12),
              ...steps.asMap().entries.map((entry) {
                final i = entry.key;
                final step = entry.value;
                return Padding(
                  padding: EdgeInsets.only(
                      bottom: i < steps.length - 1 ? 12 : 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              step.description,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textTertiary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  // ==================== How It Works ====================
  Widget _buildHowItWorks() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          _howItWorksRow(
            Icons.bolt_rounded,
            AppColors.amber,
            'Capture',
            'Type your thought and press Return. Saved instantly to local storage.',
          ),
          const SizedBox(height: 14),
          _howItWorksRow(
            Icons.auto_awesome_rounded,
            AppColors.sage,
            'Analyze',
            'AI extracts topic, keywords, and category. Works offline with local analysis.',
          ),
          const SizedBox(height: 14),
          _howItWorksRow(
            Icons.lightbulb_outline_rounded,
            AppColors.amber,
            'Nudge',
            'Optional: AI gives you a clear next step to turn thoughts into action.',
          ),
          const SizedBox(height: 14),
          _howItWorksRow(
            Icons.merge_rounded,
            const Color(0xFF8FAABE),
            'Organize',
            'Related thoughts are automatically merged into topic documents. Smart matching prevents duplicate topics.',
          ),
        ],
      ),
    );
  }

  Widget _howItWorksRow(
      IconData icon, Color color, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textTertiary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== Shared Helpers ====================
  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.textTertiary,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _statusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? AppColors.sageSoft : AppColors.amberSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: active ? AppColors.sage : AppColors.amber,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            active ? 'AI analysis active' : 'Local analysis only',
            style: TextStyle(
              fontSize: 11,
              color: active ? AppColors.sage : AppColors.amber,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 0.5),
    );
  }
}

class _GuideStep {
  final String title;
  final String description;
  const _GuideStep(this.title, this.description);
}
