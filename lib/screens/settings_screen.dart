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
  int _expandedGuide = -1;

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
              '\u8BBE\u7F6E',
              style: TextStyle(
                fontSize: 26, fontWeight: FontWeight.w300,
                color: AppColors.textPrimary, letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 28),
            _sectionLabel('AI \u914D\u7F6E'),
            const SizedBox(height: 10),
            _buildAIConfig(provider),
            const SizedBox(height: 20),
            _buildSuggestionToggle(provider),
            const SizedBox(height: 28),
            _sectionLabel('\u6570\u636E\u6982\u89C8'),
            const SizedBox(height: 10),
            _buildStats(provider),
            const SizedBox(height: 28),
            _sectionLabel('\u5FEB\u901F\u542F\u52A8\u6307\u5357'),
            const SizedBox(height: 6),
            const Text(
              '\u8BBE\u7F6E\u4E00\u952E\u5FEB\u901F\u8BB0\u5F55',
              style: TextStyle(fontSize: 13, color: AppColors.textTertiary, height: 1.4),
            ),
            const SizedBox(height: 12),
            _buildQuickLaunchGuides(),
            const SizedBox(height: 28),
            _sectionLabel('\u4F7F\u7528\u65B9\u6CD5'),
            const SizedBox(height: 10),
            _buildHowItWorks(),
            const SizedBox(height: 32),
            Center(
              child: Column(
                children: [
                  Text(
                    'Flash Thought  v3.0',
                    style: TextStyle(fontSize: 11, color: AppColors.textTertiary, letterSpacing: 0.3),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '\u4EE5\u601D\u7EF4\u7684\u901F\u5EA6\u6355\u6349\u7075\u611F',
                    style: TextStyle(fontSize: 11, color: AppColors.borderLight),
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

  Widget _buildAIConfig(ThoughtProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16, color: AppColors.sage),
              SizedBox(width: 8),
              Text('\u667A\u8C31 GLM API \u5BC6\u94A5',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 6),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 12, color: AppColors.textTertiary, height: 1.5),
              children: [
                const TextSpan(text: '\u7528\u4E8E AI \u4E3B\u9898\u5206\u6790\u548C\u667A\u80FD\u5F52\u7C7B\u3002\n'),
                const TextSpan(text: '\u5728 '),
                TextSpan(
                  text: 'open.bigmodel.cn',
                  style: TextStyle(color: AppColors.sage, fontWeight: FontWeight.w500),
                ),
                const TextSpan(text: ' \u514D\u8D39\u83B7\u53D6'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _apiKeyController,
            obscureText: _obscureKey,
            style: const TextStyle(fontSize: 13, fontFamily: 'monospace', color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: '\u7C98\u8D34 API \u5BC6\u94A5',
              hintStyle: const TextStyle(fontFamily: 'monospace', color: AppColors.textTertiary),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _obscureKey = !_obscureKey),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        _obscureKey ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 16, color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      provider.updateApiKey(_apiKeyController.text.trim());
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('API \u5BC6\u94A5\u5DF2\u4FDD\u5B58')),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(6)),
                      child: const Text('\u4FDD\u5B58',
                          style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500)),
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

  Widget _buildSuggestionToggle(ThoughtProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(color: AppColors.amberSoft, borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.lightbulb_outline_rounded, size: 17, color: AppColors.amber),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('\u884C\u52A8\u5EFA\u8BAE',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                    SizedBox(height: 1),
                    Text('AI \u5728\u6BCF\u6B21\u8BB0\u5F55\u540E\u7ED9\u51FA\u660E\u786E\u7684\u4E0B\u4E00\u6B65\u884C\u52A8',
                        style: TextStyle(fontSize: 12, color: AppColors.textTertiary, height: 1.3)),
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
                    if (states.contains(WidgetState.selected)) return AppColors.amber;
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
              decoration: BoxDecoration(color: AppColors.amberSoft, borderRadius: BorderRadius.circular(8)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.format_quote_rounded, size: 14, color: AppColors.amber),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.apiKey.isNotEmpty
                          ? 'AI \u5C06\u6839\u636E\u4F60\u7684\u60F3\u6CD5\u5185\u5BB9\u751F\u6210\u4E2A\u6027\u5316\u5EFA\u8BAE\u3002'
                          : '\u5F53\u524D\u4F7F\u7528\u5185\u7F6E\u5EFA\u8BAE\u3002\u6DFB\u52A0 API \u5BC6\u94A5\u540E\u53EF\u83B7\u5F97 AI \u4E2A\u6027\u5316\u5EFA\u8BAE\u3002',
                      style: const TextStyle(fontSize: 12, color: AppColors.amber, height: 1.4),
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

  Widget _buildStats(ThoughtProvider provider) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          _statRow('\u5DF2\u6355\u6349\u60F3\u6CD5', '${provider.totalThoughts}'),
          _divider(),
          _statRow('\u5DF2\u7EC4\u7EC7\u4E3B\u9898', '${provider.totalDocuments}'),
          _divider(),
          _statRow('\u5DF2\u5B8C\u6210\u4EFB\u52A1', '${provider.completedCount}'),
          _divider(),
          _statRow('\u5206\u6790\u5F15\u64CE', provider.apiKey.isNotEmpty ? 'GLM-4-Flash' : '\u672C\u5730'),
        ],
      ),
    );
  }

  Widget _buildQuickLaunchGuides() {
    return Column(
      children: [
        _buildGuideCard(index: 0, icon: Icons.phone_iphone_rounded,
            title: 'iPhone', subtitle: 'Back Tap / \u5FEB\u6377\u6307\u4EE4',
            color: AppColors.textPrimary, steps: [
              _GuideStep('\u6253\u5F00\u8BBE\u7F6E', '\u8FDB\u5165 \u8F85\u52A9\u529F\u80FD > \u89E6\u63A7 > \u8F7B\u70B9\u80CC\u9762'),
              _GuideStep('\u9009\u62E9\u8F7B\u70B9\u4E24\u4E0B\u6216\u4E09\u4E0B', '\u6307\u5B9A\u6253\u5F00 Flash Thought \u6216\u901A\u8FC7 URL Scheme \u542F\u52A8'),
              _GuideStep('\u66FF\u4EE3\u65B9\u6848\uFF1A\u6DFB\u52A0\u5230\u63A7\u5236\u4E2D\u5FC3', '\u957F\u6309\u5E94\u7528\u56FE\u6807 > \u6DFB\u52A0\u5FEB\u6377\u65B9\u5F0F'),
            ]),
        const SizedBox(height: 8),
        _buildGuideCard(index: 1, icon: Icons.android_rounded,
            title: 'Android', subtitle: '\u5FEB\u901F\u78C1\u8D34 / \u5C0F\u7EC4\u4EF6 / \u624B\u52BF',
            color: AppColors.sage, steps: [
              _GuideStep('\u5FEB\u901F\u8BBE\u7F6E\u78C1\u8D34', '\u4E0B\u62C9\u901A\u77E5\u680F > \u7F16\u8F91\u78C1\u8D34 > \u62D6\u62FD Flash Thought'),
              _GuideStep('\u4E3B\u5C4F\u5E55\u5C0F\u7EC4\u4EF6', '\u957F\u6309\u4E3B\u5C4F\u5E55 > \u5C0F\u7EC4\u4EF6 > \u653E\u7F6E\u6355\u6349\u5C0F\u7EC4\u4EF6'),
              _GuideStep('\u624B\u52BF\u542F\u52A8', '\u90E8\u5206\u624B\u673A\u652F\u6301\u53CC\u51FB\u80CC\u9762\u624B\u52BF\uFF0C\u8BF7\u68C0\u67E5 \u8BBE\u7F6E > \u7CFB\u7EDF > \u624B\u52BF'),
            ]),
        const SizedBox(height: 8),
        _buildGuideCard(index: 2, icon: Icons.devices_rounded,
            title: '\u901A\u7528', subtitle: '\u9002\u7528\u4E8E\u6240\u6709\u8BBE\u5907',
            color: AppColors.amber, steps: [
              _GuideStep('URL Scheme', '\u4F7F\u7528 flashthought://capture \u4ECE\u4EFB\u4F55\u81EA\u52A8\u5316\u5E94\u7528\u6253\u5F00'),
              _GuideStep('\u5E94\u7528\u56FE\u6807', '\u6253\u5F00\u5E94\u7528\u540E\u70B9\u51FB\u5E95\u90E8 + \u6309\u94AE\u5373\u53EF\u8BB0\u5F55'),
            ]),
      ],
    );
  }

  Widget _buildGuideCard({
    required int index, required IconData icon,
    required String title, required String subtitle,
    required Color color, required List<_GuideStep> steps,
  }) {
    final isExpanded = _expandedGuide == index;
    return GestureDetector(
      onTap: () => setState(() => _expandedGuide = isExpanded ? -1 : index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250), curve: Curves.easeInOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isExpanded ? AppColors.surface : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isExpanded ? color.withValues(alpha: 0.3) : AppColors.borderLight, width: isExpanded ? 1 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(width: 32, height: 32,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 18, color: color)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
              ])),
              AnimatedRotation(
                turns: isExpanded ? 0.5 : 0, duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: AppColors.textTertiary),
              ),
            ]),
            if (isExpanded) ...[
              const SizedBox(height: 16),
              Container(height: 0.5, color: AppColors.borderLight),
              const SizedBox(height: 12),
              ...steps.asMap().entries.map((entry) {
                final i = entry.key;
                final step = entry.value;
                return Padding(
                  padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 12 : 0),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 20, height: 20, alignment: Alignment.center,
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text('${i + 1}', style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600))),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(step.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary, height: 1.3)),
                      const SizedBox(height: 2),
                      Text(step.description, style: const TextStyle(fontSize: 12, color: AppColors.textTertiary, height: 1.4)),
                    ])),
                  ]),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHowItWorks() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(children: [
        _howItWorksRow(Icons.bolt_rounded, AppColors.amber, '\u6355\u6349',
            '\u8F93\u5165\u60F3\u6CD5\u5E76\u70B9\u51FB\u53D1\u9001\u3002\u5373\u65F6\u4FDD\u5B58\u5230\u672C\u5730\u5B58\u50A8\u3002'),
        const SizedBox(height: 14),
        _howItWorksRow(Icons.auto_awesome_rounded, AppColors.sage, '\u5206\u6790',
            'AI \u63D0\u53D6\u4E3B\u9898\u3001\u5173\u952E\u8BCD\u548C\u5206\u7C7B\u3002\u79BB\u7EBF\u65F6\u4F7F\u7528\u672C\u5730\u5206\u6790\u3002'),
        const SizedBox(height: 14),
        _howItWorksRow(Icons.lightbulb_outline_rounded, AppColors.amber, '\u5EFA\u8BAE',
            '\u53EF\u9009\uFF1AAI \u7ED9\u51FA\u660E\u786E\u7684\u4E0B\u4E00\u6B65\u884C\u52A8\uFF0C\u5C06\u60F3\u6CD5\u53D8\u6210\u884C\u52A8\u3002'),
        const SizedBox(height: 14),
        _howItWorksRow(Icons.merge_rounded, const Color(0xFF8FAABE), '\u7EC4\u7EC7',
            '\u76F8\u5173\u60F3\u6CD5\u81EA\u52A8\u5F52\u5165\u4E3B\u9898\u6587\u6863\u3002\u667A\u80FD\u5339\u914D\u9632\u6B62\u91CD\u590D\u3002'),
        const SizedBox(height: 14),
        _howItWorksRow(Icons.check_circle_outline_rounded, AppColors.sage, '\u5B8C\u6210',
            '\u70B9\u51FB\u5B8C\u6210\u89E6\u53D1\u6492\u82B1\u52A8\u6548\uFF0C\u5728\u6210\u5C31\u9875\u9762\u67E5\u770B\u6C47\u603B\u3002'),
      ]),
    );
  }

  Widget _howItWorksRow(IconData icon, Color color, String title, String desc) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 28, height: 28,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(7)),
        child: Icon(icon, size: 15, color: color)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.textTertiary, height: 1.4)),
      ])),
    ]);
  }

  Widget _sectionLabel(String text) {
    return Text(text, style: const TextStyle(
      fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textTertiary, letterSpacing: 0.8));
  }

  Widget _statusBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? AppColors.sageSoft : AppColors.amberSoft, borderRadius: BorderRadius.circular(6)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6,
          decoration: BoxDecoration(color: active ? AppColors.sage : AppColors.amber, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(active ? 'AI \u5206\u6790\u5DF2\u542F\u7528' : '\u4EC5\u672C\u5730\u5206\u6790',
          style: TextStyle(fontSize: 11, color: active ? AppColors.sage : AppColors.amber, fontWeight: FontWeight.w500)),
      ]),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary))),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
      ]),
    );
  }

  Widget _divider() {
    return const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider(height: 0.5));
  }
}

class _GuideStep {
  final String title;
  final String description;
  const _GuideStep(this.title, this.description);
}
