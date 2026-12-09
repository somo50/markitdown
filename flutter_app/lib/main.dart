import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MarkItDownApp());

class MarkItDownApp extends StatelessWidget {
  const MarkItDownApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MarkItDown',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF426BCE)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF86A8FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      themeMode: ThemeMode.system,
      home: const ConverterHome(),
    );
  }
}

class ConverterHome extends StatefulWidget {
  const ConverterHome({super.key});

  @override
  State<ConverterHome> createState() => _ConverterHomeState();
}

class _ConverterHomeState extends State<ConverterHome> {
  final List<String> _files = [];
  String _markdown = '';
  String _status = 'Choose a document to begin.';
  bool _busy = false;
  String? _activeFile;

  Future<void> _pickFiles() async {
    final selected = await openFiles(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'Documents',
          extensions: [
            'pdf', 'docx', 'pptx', 'xlsx', 'xls', 'csv', 'txt', 'md',
            'html', 'htm', 'json', 'xml', 'epub', 'png', 'jpg', 'jpeg',
            'wav', 'mp3', 'zip', 'ipynb', 'msg',
          ],
        ),
      ],
    );
    if (selected.isEmpty || !mounted) return;
    setState(() {
      for (final file in selected) {
        if (!_files.contains(file.path)) _files.add(file.path);
      }
      _status = '${_files.length} file(s) ready.';
    });
  }

  Future<void> _convertAll() async {
    if (_files.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _markdown = '';
      _status = 'Converting documents…';
    });

    final output = StringBuffer();
    var succeeded = 0;
    final errors = <String>[];

    for (final path in List<String>.from(_files)) {
      if (!mounted) return;
      setState(() => _activeFile = path.split(Platform.pathSeparator).last);
      try {
        final result = await Process.run(
          'python3',
          ['-m', 'markitdown', path],
          stdoutEncoding: utf8,
          stderrEncoding: utf8,
        );
        if (result.exitCode != 0) {
          errors.add('${_activeFile}: ${result.stderr.toString().trim()}');
          continue;
        }
        if (succeeded > 0) output.writeln('\n\n---\n\n');
        output.writeln('# ${_activeFile}\n');
        output.write(result.stdout.toString());
        succeeded++;
      } on ProcessException catch (error) {
        errors.add('Could not start Python: ${error.message}');
        break;
      } catch (error) {
        errors.add('${_activeFile}: $error');
      }
    }

    if (!mounted) return;
    setState(() {
      _markdown = output.toString().trim();
      _busy = false;
      _activeFile = null;
      _status = errors.isEmpty
          ? 'Converted $succeeded of ${_files.length} file(s).'
          : 'Converted $succeeded file(s); ${errors.length} error(s).';
    });
    if (errors.isNotEmpty) _showMessage(errors.join('\n\n'));
  }

  Future<void> _saveMarkdown() async {
    if (_markdown.isEmpty) return;
    final location = await getSaveLocation(
      suggestedName: 'converted-document.md',
      acceptedTypeGroups: [XTypeGroup(label: 'Markdown', extensions: ['md'])],
    );
    if (location == null) return;
    await File(location.path).writeAsString(_markdown);
    if (mounted) _showMessage('Markdown saved successfully.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  String _name(String path) => path.split(Platform.pathSeparator).last;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(Icons.description_outlined,
                        color: colors.onPrimaryContainer, size: 27),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MarkItDown',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        Text('Document to Markdown converter',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  if (_busy)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 290,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('FILES',
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                          letterSpacing: 1.2,
                                          color: colors.onSurfaceVariant)),
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: _busy ? null : _pickFiles,
                                icon: const Icon(Icons.add),
                                label: const Text('Add documents'),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _files.isEmpty
                                    ? Center(
                                        child: Text(
                                          'Your selected files\nwill appear here.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: colors.onSurfaceVariant),
                                        ),
                                      )
                                    : ListView.separated(
                                        itemCount: _files.length,
                                        separatorBuilder: (_, __) =>
                                            const Divider(height: 1),
                                        itemBuilder: (context, index) {
                                          final path = _files[index];
                                          return ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            leading: const Icon(
                                                Icons.insert_drive_file_outlined),
                                            title: Text(_name(path),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis),
                                            trailing: IconButton(
                                              tooltip: 'Remove file',
                                              onPressed: _busy
                                                  ? null
                                                  : () => setState(
                                                      () => _files.removeAt(index)),
                                              icon: const Icon(Icons.close,
                                                  size: 18),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                              FilledButton.icon(
                                onPressed: _files.isNotEmpty && !_busy
                                    ? _convertAll
                                    : null,
                                icon: const Icon(Icons.auto_awesome),
                                label: const Text('Convert to Markdown'),
                              ),
                              const SizedBox(height: 10),
                              Text(_status,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                          color: colors.onSurfaceVariant)),
                              if (_busy && _activeFile != null) ...[
                                const SizedBox(height: 6),
                                Text('Processing $_activeFile',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('Markdown preview',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700)),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _markdown.isNotEmpty
                                        ? _saveMarkdown
                                        : null,
                                    icon: const Icon(Icons.save_alt, size: 18),
                                    label: const Text('Save .md'),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    tooltip: 'Copy Markdown',
                                    onPressed: _markdown.isEmpty
                                        ? null
                                        : () async {
                                            // Clipboard is handled by Flutter.
                                            await ClipboardBridge.copy(_markdown);
                                            if (mounted) {
                                              _showMessage('Copied to clipboard.');
                                            }
                                          },
                                    icon: const Icon(Icons.copy_outlined),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              Expanded(
                                child: _markdown.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.article_outlined,
                                                size: 46,
                                                color: colors.outline),
                                            const SizedBox(height: 12),
                                            Text('Your Markdown will show here',
                                                style: TextStyle(
                                                    color: colors
                                                        .onSurfaceVariant)),
                                          ],
                                        ),
                                      )
                                    : SelectableText(
                                        _markdown,
                                        style: const TextStyle(
                                          fontFamily: 'Menlo',
                                          fontSize: 12.5,
                                          height: 1.55,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ClipboardBridge {
  static Future<void> copy(String value) async {
    // Imported lazily through Flutter's services clipboard API.
    await ClipboardBridgePlatform.copy(value);
  }
}

class ClipboardBridgePlatform {
  static Future<void> copy(String value) async {
    // Implemented with the standard Flutter clipboard service.
    await ServicesClipboard.set(value);
  }
}

class ServicesClipboard {
  static Future<void> set(String value) async {
    // This indirection keeps clipboard usage in one place.
    await Clipboard.setData(ClipboardData(text: value));
  }
}
