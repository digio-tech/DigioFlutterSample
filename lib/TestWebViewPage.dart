import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TestWebViewPage extends StatefulWidget {
  final String docId;
  final String identifier;
  final String token;
  final String environment;

  const TestWebViewPage({
    Key? key,
    required this.docId,
    required this.identifier,
    required this.token,
    required this.environment,
  }) : super(key: key);

  @override
  State<TestWebViewPage> createState() => _TestWebViewPageState();
}

class _TestWebViewPageState extends State<TestWebViewPage> {
  late final WebViewController _controller;
  static const String YOUR_REDIRECTION_URL = "your-redirect-url.in";

  @override
  void initState() {
    super.initState();
    requestPermissions();
    initializeWebView();
  }

  Future<void> requestPermissions() async {
    await [
      Permission.camera,
      Permission.microphone,
      Permission.location,
    ].request();
  }

  void initializeWebView() {
    final url = getUrl();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) async {
            final uri = Uri.parse(request.url);
            // Match the redirect target by host, not substring — the initial
            // URL carries redirect_url=... as a query param and would otherwise
            // trigger a false match (iOS fires this on the first load).
            if (uri.host == YOUR_REDIRECTION_URL) {
              parseResult(uri);
              return NavigationDecision.prevent;
            }
            if (uri.scheme != 'http' &&
                uri.scheme != 'https' &&
                uri.scheme != 'about') {
              await _launchExternalApp(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  String getUrl() {
    final baseUrl = widget.environment.toLowerCase() == "production"
        ? "https://app.digio.in"
        : "https://ext.digio.in";
    final txnId = DateTime.now().millisecondsSinceEpoch.toString();
    final url = StringBuffer(
        "$baseUrl/#/gateway/login/${widget.docId}/$txnId/${widget.identifier}");

    final theme = {
      "PRIMARY_COLOR": "#0261B0",
      "SECONDARY_COLOR": "#141414",
      "FONT_FAMILY": "Unbounded",
      "FONT_URL":
      "https://fonts.googleapis.com/css2?family=Unbounded:wght@200&display=swap",
      "FONT_FORMAT": ""
    };

    final params = {
      "logo": "https://www.digio.in/images/digio_blue.png",
      "token_id": widget.token,
      "theme": Uri.encodeComponent(jsonEncode(theme)),
      "redirect_url": "https://$YOUR_REDIRECTION_URL"
    };

    bool first = true;
    for (var entry in params.entries) {
      url.write(first ? '?' : '&');
      first = false;
      url.write('${entry.key}=${entry.value}');
    }

    return url.toString();
  }

  Future<void> _launchExternalApp(String url) async {
    debugPrint('UPI intercept: $url');

    Uri uri = Uri.parse(url);
    String? androidPackage;

    // Android Chromium-style intent:// URLs: intent://<host><path>#Intent;scheme=<s>;package=<p>;...;S.browser_fallback_url=<u>;end
    if (uri.scheme == 'intent') {
      final schemeMatch = RegExp(r'scheme=([^;]+)').firstMatch(url);
      final packageMatch = RegExp(r'package=([^;]+)').firstMatch(url);
      final fallbackMatch =
      RegExp(r'S\.browser_fallback_url=([^;]+)').firstMatch(url);
      final hashIndex = url.indexOf('#');
      final hostAndPath = hashIndex > 0
          ? url.substring('intent://'.length, hashIndex)
          : url.substring('intent://'.length);

      if (schemeMatch != null) {
        uri = Uri.parse('${schemeMatch.group(1)}://$hostAndPath');
      } else if (fallbackMatch != null) {
        uri = Uri.parse(Uri.decodeComponent(fallbackMatch.group(1)!));
      }
      androidPackage = packageMatch?.group(1);
      debugPrint(
          'UPI intent unwrap → scheme=${uri.scheme}, package=$androidPackage, target=$uri');
    }

    // Try to launch directly. canLaunchUrl is intentionally NOT used as a gate
    // because on Android it can return false even when the app is installed
    // (host/scheme not exactly matched by <queries>), causing silent no-ops.
    bool launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('UPI launch failed for ${uri.scheme}://: $e');
    }
    if (launched) return;

    if (Platform.isIOS) {
      await _promptInstallStore(
        displayName: uri.scheme,
        storeUri: Uri.parse('https://apps.apple.com/search?term=${uri.scheme}'),
      );
    } else if (Platform.isAndroid) {
      // If we know the package, use it — both for the dialog copy and for a
      // direct Play Store deep-link (market://details?id= opens the Play Store
      // app itself; https:// fallback works for devices without it).
      if (androidPackage != null && androidPackage.isNotEmpty) {
        await _promptInstallStore(
          displayName: androidPackage,
          storeUri: Uri.parse('market://details?id=$androidPackage'),
          httpsFallback: Uri.parse(
              'https://play.google.com/store/apps/details?id=$androidPackage'),
        );
      } else {
        final query = uri.scheme == 'intent' || uri.scheme.isEmpty
            ? 'upi'
            : uri.scheme;
        await _promptInstallStore(
          displayName: query,
          storeUri: Uri.parse(
              'https://play.google.com/store/search?q=$query&c=apps'),
        );
      }
    }
  }

  Future<void> _promptInstallStore({
    required String displayName,
    required Uri storeUri,
    Uri? httpsFallback,
  }) async {
    if (!mounted) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('UPI app not installed'),
        content: Text(
            'The selected UPI app ($displayName) is not installed on this device. Would you like to install it?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Install'),
          ),
        ],
      ),
    );
    if (proceed != true) return;

    try {
      final ok =
      await launchUrl(storeUri, mode: LaunchMode.externalApplication);
      if (ok) return;
    } catch (e) {
      debugPrint('Store launch failed for $storeUri: $e');
    }
    if (httpsFallback != null) {
      await launchUrl(httpsFallback, mode: LaunchMode.externalApplication);
    }
  }

  void parseResult(Uri uri) {
    final status = uri.queryParameters["status"];
    final digioDocId = uri.queryParameters["digio_doc_id"];
    final message = uri.queryParameters["message"];

    debugPrint("DigioResponse: status=$status, docId=$digioDocId, message=$message");

    Navigator.pop(context, uri.toString()); // Return result to previous screen
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Web View")),
      body: WebViewWidget(controller: _controller),
    );
  }
}
