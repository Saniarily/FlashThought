import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/thought_provider.dart';
import 'services/data_store.dart';
import 'screens/home_screen.dart';
import 'widgets/quick_capture_overlay.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DataStore().init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThoughtProvider()..init(),
      child: const FlashThoughtApp(),
    ),
  );
}

class FlashThoughtApp extends StatefulWidget {
  const FlashThoughtApp({super.key});

  /// Global navigator key — enables deep link from any context
  static final navigatorKey = GlobalKey<NavigatorState>();

  /// Call this from anywhere to open the capture overlay
  static void openCapture() {
    final ctx = navigatorKey.currentContext;
    if (ctx != null) {
      QuickCaptureOverlay.show(ctx);
    }
  }

  @override
  State<FlashThoughtApp> createState() => _FlashThoughtAppState();
}

class _FlashThoughtAppState extends State<FlashThoughtApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Check if app was launched with a capture intent on cold start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleInitialUri();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Handle cold-start deep link: flashthought://capture
  void _handleInitialUri() {
    // On web platform, check URL parameters
    // On mobile, this would integrate with uni_links / app_links package
    // For now, the app supports being opened via URL scheme through
    // platform-specific configuration (iOS URL Types / Android intent-filter)
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: FlashThoughtApp.navigatorKey,
      title: 'Flash Thought',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomeScreen(),
      // Handle named routes for deep linking
      onGenerateRoute: (settings) {
        if (settings.name == '/capture') {
          return MaterialPageRoute(
            builder: (_) => const _CaptureEntryScreen(),
          );
        }
        return null;
      },
    );
  }
}

/// Thin entry screen that opens HomeScreen then immediately shows capture overlay.
/// Used when app is launched via deep link or URL scheme.
class _CaptureEntryScreen extends StatefulWidget {
  const _CaptureEntryScreen();

  @override
  State<_CaptureEntryScreen> createState() => _CaptureEntryScreenState();
}

class _CaptureEntryScreenState extends State<_CaptureEntryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Replace this screen with Home then show capture overlay
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
      // Slight delay to let home screen settle
      Future.delayed(const Duration(milliseconds: 300), () {
        FlashThoughtApp.openCapture();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFFAFAF8),
      body: SizedBox.shrink(),
    );
  }
}
