import 'package:flutter/material.dart';

void main() => runApp(const HexaBlockApp());

class HexaBlockApp extends StatelessWidget {
  const HexaBlockApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'HexaBlock Suite',
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
        home: const HomeScreen(),
      );
}

/// A shell only. Game screens and ViewModels will be added after the engine.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('HexaBlock Suite')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Cuatro juegos, un solo motor',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            for (final name in ['Hexa Lines', 'Hexa Fit', 'Hexa Sort', 'Hexa Merge'])
              Card(
                child: ListTile(
                  title: Text(name),
                  subtitle: const Text('Pantalla en construcción'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: Text(name)),
                        body: const Center(child: Text('Motor en desarrollo')),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}
