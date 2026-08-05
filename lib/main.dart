import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kyc_workflow/digio_config.dart';
import 'package:kyc_workflow/environment.dart';
import 'package:kyc_workflow/gateway_event.dart';
import 'package:kyc_workflow/kyc_workflow.dart';
import 'package:kyc_workflow/stateless/selfie_config.dart';
import 'package:kyc_workflow/stateless/stateless_config.dart';
import 'package:kyc_workflow/stateless/stateless_event.dart';
import 'package:kyc_workflow/stateless/stateless_feature.dart';
import 'package:kyc_workflow/stateless/stateless_response.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:kyc_workflow/service_mode.dart';
import 'dart:collection';
import 'package:flutter_me/TestWebViewPage.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;
  String _workflowResult = '';
  String _statelessResult = '';
  String _statelessEvent = '';

  @override
  void initState() {
    super.initState();
    requestPermissions();
  }
  void _incrementCounter() {
    setState(() {
      // This call to setState tells the Flutter framework that something has
      // changed in this State, which causes it to rerun the build method below
      // so that the display can reflect the updated values. If we changed
      // _counter without calling setState(), then the build method would not be
      // called again, and so nothing would appear to happen.
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text(
              'Click on + button to start',
            ),
            Text('KYC result: $_workflowResult'),
            const SizedBox(height: 20),
            Text('Stateless result: $_statelessResult'),
            const SizedBox(height: 6),
            Text('Stateless event: $_statelessEvent'),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'kyc_btn',
            onPressed: startKycWorkflow,
            tooltip: 'Start KYC Workflow',
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'webview_btn',
            onPressed: openTestWebView,
            tooltip: 'Open TestWebView',
            child: const Icon(Icons.web),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'stateless',
            onPressed: startStatelessFlow,
            tooltip: 'Start Stateless Flow',
            backgroundColor: Colors.deepPurple,
            child: const Icon(Icons.bolt),
          ),
        ],
      ),
    );
  }

  Future<void> startKycWorkflow() async {
    var workflowResult;
    // Platform messages may fail, so we use a try/catch PlatformException.
    // We also handle the message potentially returning null.
    try {
      var digioConfig = DigioConfig();
      digioConfig.theme.primaryColor = "#32a83a";
      digioConfig.logo = "";
      digioConfig.environment = Environment.PRODUCTION;
      digioConfig.serviceMode = ServiceMode.OTP;

      final _kycWorkflowPlugin = KycWorkflow(digioConfig);
      _kycWorkflowPlugin.setGatewayEventListener((GatewayEvent? gatewayEvent) {
        print("gateway funnel event ${gatewayEvent?.event}");
      });

      HashMap<String, String> additionalData = HashMap<String, String>();
      additionalData["dg_disable_upi_collect_flow"] = "false"; // optional for mandate

      workflowResult = await _kycWorkflowPlugin.start(
          "KID2607XXXX8MMHKLSP2HLQPJY",
          "akash.kumar@digio.in",
          "GWT2607301XXXXXCACK7YMGV96XMS",
          additionalData
      );
      print('workflowResult : ' + workflowResult.toString());
    } on PlatformException {
      workflowResult = 'Failed to get platform version.';
    }

    // If the widget was removed from the tree while the asynchronous platform
    // message was in flight, we want to discard the reply rather than calling
    // setState to update our non-existent appearance.
    if (!mounted) return;

    setState(() {
      _workflowResult = workflowResult.toString();
    });
  }

  void openTestWebView() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TestWebViewPage(
          docId: "ENA260805XXXX2W75MQQXQKA8UP",
          identifier: "akash.kumar@digio.in",
          token: "GWT2608051657XXXXGTZFEIN2S",
          environment: "PRODUCTION",
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _workflowResult = "WebView Result:\n$result";
      });
    }
  }

  Future<void> requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.microphone,
      Permission.location,
    ].request();

    if (statuses[Permission.camera]?.isGranted ?? false) {
      print("Camera permission granted.");
    }
    if (statuses[Permission.microphone]?.isGranted ?? false) {
      print("Microphone permission granted.");
    }
    if (statuses[Permission.location]?.isGranted ?? false) {
      print("Location permission granted.");
    }

    // Handle denied permissions if needed
    if (statuses[Permission.camera]?.isDenied ?? false) {
      print("Camera permission denied.");
    }
    if (statuses[Permission.microphone]?.isDenied ?? false) {
      print("Microphone permission denied.");
    }
    if (statuses[Permission.location]?.isDenied ?? false) {
      print("Location permission denied.");
    }
  }

  Future<void> startStatelessFlow() async {
    setState(() {
      _statelessResult = 'Running…';
      _statelessEvent = '';
    });

    String resultText;
    try {
      // DigioConfig is required by the KycWorkflow constructor but is not used
      // by the stateless flow — only the per-flow StatelessConfig matters.
      final workflow = KycWorkflow(DigioConfig());

      workflow.setStatelessEventListener((StatelessEvent event) {
        print('stateless event ${event.screen}/${event.action}');
        if (!mounted) return;
        setState(() {
          _statelessEvent = '${event.screen ?? '-'} / ${event.action ?? '-'}';
        });
      });

      final config = StatelessConfig(
          environment: Environment.PRODUCTION,
          clientId: '', // your client id
          token: '', // JWT token
          features: [
            StatelessFeature.SELFIE
          ],
          selfieConfig: SelfieConfig(
            autoCapture: false,
            showInstruction: false,
            hasGeotagging: true,
            logoUrl: 'https://www.digio.in/images/digio_blue.png',
          )
      );

      final StatelessResponse response = await workflow.startStateless(config);
      resultText = '${response}';
      // '${response.status} | ${response.results.length} task(s) | error: ${response.error ?? '-'}';
      print('stateless response: $response');
    } on PlatformException catch (e) {
      resultText = 'PlatformException ${e.code}: ${e.message}';
    } catch (e) {
      resultText = 'Error: $e';
    }

    if (!mounted) return;
    setState(() {
      _statelessResult = resultText;
    });
  }
}
