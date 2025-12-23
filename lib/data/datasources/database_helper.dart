import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/ocr_record.dart';

class DatabaseHelper {
  // PATTERN SINGLETON :
  // On s'assure qu'on a UNE SEULE instance de cette classe dans toute l'app.
  // C'est crucial pour ne pas ouvrir 50 connexions à la base de données en même temps.
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // INITIALISATION DU SINGLETON :
  // Si la base est déjà ouverte, on la renvoie. Sinon, on l'initialise.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('ocr_history.db');
    return _database!;
  }

  // OUVERTURE DU FICHIER :
  // Trouve le chemin physique sur le téléphone et ouvre le fichier .db
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path, 
      version: 3, // Numéro de version de la base. Si on change la structure, on augmente ce chiffre.
      onCreate: _createDB, // Appelé la première fois (installation)
      onUpgrade: _onUpgrade, // Appelé quand version change (mise à jour app)
    );
  }

  // CRÉATION DES TABLES :
  // C'est du SQL standard. On définit les colonnes de nos tables.
  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const nullableTextType = 'TEXT';
    
    // History Table
    await db.execute('''
CREATE TABLE history ( 
  id $idType, 
  imagePath $nullableTextType,
  extractedText $textType,
  date $textType,
  type $textType
  )
''');

    // Settings Table
    await db.execute('''
CREATE TABLE settings (
  key TEXT PRIMARY KEY,
  value TEXT
)
''');
  }

  // MIGRATION DE DONNÉES
  // C'est ici qu'on gère les mises à jour sans perdre les données utilisateur.
  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Si l'utilisateur avait la version 1 et passe à la version 2 ou plus
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE history ADD COLUMN type TEXT DEFAULT "OCR"');
    }
    if (oldVersion < 3) {
      await db.execute('''
CREATE TABLE settings (
  key TEXT PRIMARY KEY,
  value TEXT
)
''');
    }
  }

  // INSERTION (CREATE) :
  // Ajoute un nouvel enregistrement. Renvoie l'ID nouvellement créé.
  Future<int> create(OCRRecord record) async {
    final db = await instance.database;
    return await db.insert('history', record.toMap());
  }

  // LECTURE PAR ID (READ ONE) :
  // Récupère une seule ligne.
  Future<OCRRecord> read(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'history',
      columns: ['id', 'imagePath', 'extractedText', 'date', 'type'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return OCRRecord.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  // LECTURE TOUTE LA LISTE (READ ALL) :
  // Récupère tout l'historique trié par date (du plus récent au plus vieux).
  Future<List<OCRRecord>> readAllRecords() async {
    final db = await instance.database;
    final result = await db.query('history', orderBy: 'date DESC');
    return result.map((json) => OCRRecord.fromMap(json)).toList();
  }

  // MISE À JOUR (UPDATE) :
  // Modifie un enregistrement existant.
  Future<int> update(OCRRecord record) async {
    final db = await instance.database;
    return db.update(
      'history',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  // SUPPRESSION (DELETE) :
  // Efface un enregistrement selon son ID.
  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete(
      'history',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> saveSetting(String key, String value) async {
    final db = await instance.database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await instance.database;
    final maps = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
    );

    if (maps.isNotEmpty) {
      return maps.first['value'] as String?;
    }
    return null;
  }

  // FERMETURE :
  // Bonne pratique pour libérer les ressources.
  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
