import '../datasources/database_helper.dart';
import '../models/ocr_record.dart';

class OCRRepository {
  final DatabaseHelper _databaseHelper;

  // PATTERN REPOSITORY :
  // Le repository sert de "façade". Le reste de l'application (les ViewModels)
  // ne sait pas que c'est du SQL derrière. Ils appellent juste "saveRecord".
  // Si demain on change SQL par Firebase, on change juste ici.
  OCRRepository(this._databaseHelper);

  // Appelle la base pour sauvegarder
  Future<int> saveRecord(OCRRecord record) => _databaseHelper.create(record);
  
  // Appelle la base pour récupérer tout
  Future<List<OCRRecord>> getHistory() => _databaseHelper.readAllRecords();
  
  // Appelle la base pour supprimer
  Future<int> deleteRecord(int id) => _databaseHelper.delete(id);

  Future<void> saveLanguagePreference(String languageCode) async {
    await _databaseHelper.saveSetting('language_pref', languageCode);
  }

  Future<String?> getLanguagePreference() async {
    return _databaseHelper.getSetting('language_pref');
  }
}
