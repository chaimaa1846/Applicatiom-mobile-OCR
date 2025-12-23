import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../viewmodels/history_view_model.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // INITIALISATION :
    // On charge l'historique dès que l'écran est prêt.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<HistoryViewModel>(context, listen: false).loadHistory();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<HistoryViewModel>(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.05),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search text...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty 
                  ? IconButton(
                      icon: const Icon(Icons.clear), 
                      onPressed: () {
                        _searchController.clear();
                        viewModel.search('');
                      },
                    )
                  : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: theme.cardColor,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onChanged: (val) {
                setState(() {}); // Update to show/hide suffix icon
                viewModel.search(val);
              },
            ),
          ),
          
          Expanded(
            child: viewModel.isLoading
                ? const Center(child: CircularProgressIndicator())
                : viewModel.records.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history_toggle_off, size: 60, color: Colors.grey.shade400),
                            const SizedBox(height: 16),
                            Text(
                              'No history yet',
                              style: theme.textTheme.titleMedium?.copyWith(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        // LISTVIEW.BUILDER :
                        // C'est la façon optimisée d'afficher de longues listes en Flutter.
                        // Il ne crée que les éléments visibles à l'écran (Lazy Loading graphique).
                        padding: const EdgeInsets.all(16),
                        itemCount: viewModel.records.length,
                        itemBuilder: (context, index) {
                          final record = viewModel.records[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            clipBehavior: Clip.antiAlias,
                            child: Dismissible(
                              // DISMISSIBLE :
                              // Permet de supprimer un élément en le glissant (Swipe) vers la gauche.
                              // C'est un widget natif très pratique pour l'UX.
                              key: Key(record.id.toString()),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: const Icon(Icons.delete, color: Colors.white),
                              ),
                              onDismissed: (_) {
                                viewModel.deleteRecord(record.id!);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Record deleted')),
                                );
                              },
                              child: InkWell(
                                onTap: () {
                                  if (record.type == 'QR') {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('QR Content'),
                                        content: SelectableText(record.extractedText),
                                        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
                                      ),
                                    );
                                  } else {
                                    Navigator.pushNamed(
                                      context, 
                                      '/result', 
                                      arguments: record.imagePath 
                                    );
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Image Thumbnail
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: SizedBox(
                                          width: 70,
                                          height: 70,
                                          child: record.type == 'QR'
                                            ? Container(
                                                color: Colors.purple.withOpacity(0.1),
                                                child: const Icon(Icons.qr_code, color: Colors.purple, size: 30),
                                              )
                                            : (record.imagePath != null && File(record.imagePath!).existsSync()
                                                ? Image.file(File(record.imagePath!), fit: BoxFit.cover)
                                                : Container(
                                                    color: Colors.grey.shade200,
                                                    child: const Icon(Icons.image_not_supported, color: Colors.grey),
                                                  )),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      // Text Content
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              DateFormat('MMM dd, yyyy • HH:mm').format(record.date),
                                              style: theme.textTheme.bodySmall?.copyWith(
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              record.extractedText,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right, color: Colors.grey.shade400),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
