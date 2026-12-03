import 'package:flutter/material.dart';

import 'open_link_native.dart'
    if (dart.library.js_interop) 'open_link_web.dart';

void main() => runApp(const CatApp());

class CatApp extends StatelessWidget {
  const CatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Первое приложение на Flutter',
      theme: ThemeData(colorSchemeSeed: const Color(0xff315c4c)),
      home: const CatPage(),
    );
  }
}

class CatPage extends StatefulWidget {
  const CatPage({super.key});

  @override
  State<CatPage> createState() => _CatPageState();
}

class _CatPageState extends State<CatPage> {
  static const repositoryUrl = String.fromEnvironment('GITHUB_REPO_URL',
      defaultValue: 'https://github.com/danilkim188-blip/ros-vsk2-flutter');
  bool showCatLabel = false;

  Future<void> openLink(String address) async {
    final uri = Uri.tryParse(address);
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
      try {
        if (await openExternalLink(uri)) return;
      } on Exception {
        // Show the same feedback when the operating system cannot open a link.
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          address.isEmpty
              ? 'Укажите GITHUB_REPO_URL'
              : 'Не удалось открыть ссылку',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Первое приложение на Flutter')),
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                showCatLabel ? 'Это котик' : 'Нажмите на картинку',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Center(
              child: FilledButton(
                onPressed: () => openLink(repositoryUrl),
                child: const Text('GitHub проекта'),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: () => openLink('https://smolgu.ru/'),
                child: const Text('СмолГУ'),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 42),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Semantics(
                    button: true,
                    label: 'Картинка котика. Изменить текст',
                    child: InkWell(
                      onTap: () => setState(() => showCatLabel = !showCatLabel),
                      child: Image.asset(
                        'assets/cat.png',
                        width: 220,
                        height: 220,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
