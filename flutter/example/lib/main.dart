import 'package:flutter/material.dart';
import 'package:wesurvey/wesurvey.dart';

void main() {
  runApp(const WeSurveyExampleApp());
}

class WeSurveyExampleApp extends StatefulWidget {
  const WeSurveyExampleApp({super.key});

  @override
  State<WeSurveyExampleApp> createState() => _WeSurveyExampleAppState();
}

class _WeSurveyExampleAppState extends State<WeSurveyExampleApp> {
  final controller = TextEditingController();
  final logs = StringBuffer();
  bool fullScreen = false;
  WeSurveySession? session;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('WeSurvey example')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                decoration: const InputDecoration(hintText: 'https://…/s2/{sid}/{hash}/'),
              ),
              SwitchListTile(
                title: const Text('fullScreen'),
                value: fullScreen,
                onChanged: (value) => setState(() => fullScreen = value),
              ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    session = await WeSurvey.present(
                      url: controller.text,
                      configuration: WeSurveyConfiguration(
                        presentationMode: fullScreen
                            ? WeSurveyPresentationMode.fullScreen
                            : WeSurveyPresentationMode.halfSheet,
                      ),
                      onEvent: (event) {
                        setState(() {
                          logs.writeln('${event.type} ${event.payload}');
                        });
                      },
                    );
                  } catch (error) {
                    setState(() => logs.writeln('$error'));
                  }
                },
                child: const Text('Present'),
              ),
              ElevatedButton(
                onPressed: () => session?.dismiss(),
                child: const Text('Dismiss'),
              ),
              Expanded(child: SingleChildScrollView(child: Text(logs.toString()))),
            ],
          ),
        ),
      ),
    );
  }
}
