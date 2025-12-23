import 'package:flutter/material.dart';
import '../../data/repositories/ocr_repository.dart';
import '../../data/models/ocr_record.dart';

class HistoryViewModel extends ChangeNotifier {
  final OCRRepository _ocrRepository;

  HistoryViewModel(this._ocrRepository);

  List<OCRRecord> _records = [];
  List<OCRRecord> get records => _records;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // CHARGEMENT DE L'HISTORIQUE :
  // Cette méthode demande au Repository de récupérer toutes les données de la base SQLite.
  // Elle gère aussi l'état de chargement (_isLoading) pour l'UI.
  Future<void> loadHistory() async {
    _isLoading = true;
    notifyListeners();
    _records = await _ocrRepository.getHistory();
    _isLoading = false;
    notifyListeners();
  }

  // SUPPRESSION :
  // Supprime un élément de la base de données, puis recharge la liste pour que l'écran soit à jour.
  Future<void> deleteRecord(int id) async {
    await _ocrRepository.deleteRecord(id);
    await loadHistory();
  }

  // Simple search filter
  // FILTRE DE RECHERCHE :
  // Une fonction simple pour filtrer la liste affichée en fonction de la barre de recherche.
  void search(String query) async {
    // Si la recherche est vide, on recharge tout.
    if (query.isEmpty) {
      await loadHistory();
    } else {
      // Sinon, on charge tout et on filtre en mémoire (RAM).
      final all = await _ocrRepository.getHistory();
      _records = all.where((r) => r.extractedText.toLowerCase().contains(query.toLowerCase())).toList();
      notifyListeners(); // On met à jour l'UI avec la liste filtrée
    }
  }
}
