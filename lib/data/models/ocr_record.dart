// MODÈLE DE DONNÉES (POJO) :
// Représente une ligne dans notre base de données "history".
// "final" veut dire que les données ne peuvent pas être modifiées une fois créées (Immutabilité).
class OCRRecord {
  final int? id;
  final String? imagePath;
  final String extractedText;
  final DateTime date;
  final String type; // 'OCR' or 'QR'

  OCRRecord({ 
    this.id,
    this.imagePath,
    required this.extractedText,
    required this.date,
    this.type = 'OCR', // Default for backward compatibility
  });

  // CONVERSION OBJET -> MAP (POUR SQL) :
  // SQLite ne comprend que les types simples (Map). On convertit notre objet Dart ici.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'imagePath': imagePath,
      'extractedText': extractedText,
      'date': date.toIso8601String(),
      'type': type,
    };
  }

  // CONVERSION MAP -> OBJET (DEPUIS SQL) :
  // Quand on lit la base, on reçoit une Map. On la transforme en vrai objet manipulable.
  factory OCRRecord.fromMap(Map<String, dynamic> map) {
    return OCRRecord(
      id: map['id'],
      imagePath: map['imagePath'],
      extractedText: map['extractedText'],
      date: DateTime.parse(map['date']),
      type: map['type'] ?? 'OCR', // Handle old records
    );
  }
}
