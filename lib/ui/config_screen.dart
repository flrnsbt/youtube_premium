import 'package:flutter/material.dart';

class ConfigScreen extends StatelessWidget {
  const ConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.grey[900],
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'YouTube Premium App',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Features:',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              '• YouTube web app embedded',
              style: TextStyle(color: Colors.grey),
            ),
            Text(
              '• Restricted to YouTube domains only',
              style: TextStyle(color: Colors.grey),
            ),
            Text(
              '• Ad blocking enabled',
              style: TextStyle(color: Colors.grey),
            ),
            Text(
              '• Google login supported',
              style: TextStyle(color: Colors.grey),
            ),
            Text(
              '• Native-like navigation',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
