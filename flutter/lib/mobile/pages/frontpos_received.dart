// FrontPOS Support: modtagne APK'er (7. dec 2026). Supporteren sender en APK med filoverførsel; den lander i appens
// egen mappe, som Android ikke lader andre apps se. Kortet viser APK'erne med "Installer" (Androids egen
// installationsdialog, som skal godkendes på skærmen) og "Slet". Kortet vises kun, når der ligger en APK.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../common.dart';
import 'server_page.dart';

class FrontPosReceivedCard extends StatefulWidget {
  const FrontPosReceivedCard({Key? key}) : super(key: key);

  @override
  State<FrontPosReceivedCard> createState() => _FrontPosReceivedCardState();
}

class _FrontPosReceivedCardState extends State<FrontPosReceivedCard> {
  List<Map<String, dynamic>> _files = [];
  Timer? _timer;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
    // Info : En overførsel kan komme når som helst, mens skærmen er fremme.
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final json = await gFFI.invokeMethodWithResult<String>("list_received_apks");
      final files = json == null
          ? <Map<String, dynamic>>[]
          : (jsonDecode(json) as List).cast<Map<String, dynamic>>();
      if (mounted) setState(() => _files = files);
    } catch (_) {
      // Info : Ældre Android-del uden kaldet: intet kort.
    }
  }

  Future<void> _install(Map<String, dynamic> file) async {
    final answer = await gFFI
        .invokeMethodWithResult<String>("install_apk", {"path": file["path"]});
    if (!mounted) return;
    setState(() => _message = answer == "need_permission"
        ? "Giv FrontPOS Support lov til at installere apps, gå tilbage og tryk Installer igen."
        : answer == "started"
            ? null
            : "Installationen kunne ikke startes.");
  }

  Future<void> _delete(Map<String, dynamic> file) async {
    await gFFI.invokeMethodWithResult<bool>("delete_received_file", {"path": file["path"]});
    _load();
  }

  static String _size(num bytes) => bytes >= 1024 * 1024
      ? "${(bytes / 1024 / 1024).toStringAsFixed(1)} MB"
      : "${(bytes / 1024).toStringAsFixed(0)} kB";

  @override
  Widget build(BuildContext context) {
    if (_files.isEmpty) return const SizedBox.shrink();
    return PaddingCard(
      title: "Modtagne filer",
      titleIcon: const Icon(Icons.download_done, color: MyTheme.accent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final file in _files)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                const Icon(Icons.android, color: Colors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(file["name"].toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis),
                      Text(_size(file["size"] as num),
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => _install(file),
                  child: const Text("Installer"),
                ),
                IconButton(
                  tooltip: "Slet",
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(file),
                ),
              ]),
            ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_message!, style: const TextStyle(color: Colors.orange)),
            ),
        ],
      ),
    );
  }
}
