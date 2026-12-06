import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/movie.dart';

/// SQLite: cache danh sach phim (offline) + watchlist cuc bo.
class AppDatabase {
  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'movies.db');
    return openDatabase(path, version: 2, onCreate: (db, v) async {
      await db.execute(
          'CREATE TABLE category_cache(category TEXT, idx INTEGER, data TEXT, PRIMARY KEY(category, idx))');
      await db.execute('CREATE TABLE movie_cache(id INTEGER PRIMARY KEY, data TEXT)');
      await db.execute(
          'CREATE TABLE watchlist(id INTEGER PRIMARY KEY, data TEXT, watched INTEGER, my_rating REAL, added_at INTEGER)');
      await _createCustomTable(db);
    }, onUpgrade: (db, oldVersion, newVersion) async {
      // May da cai ban v1 -> chi can them bang moi, giu nguyen du lieu cu.
      if (oldVersion < 2) await _createCustomTable(db);
    });
  }

  Future<void> _createCustomTable(Database db) => db.execute(
      'CREATE TABLE IF NOT EXISTS custom_movies(id INTEGER PRIMARY KEY, data TEXT, updated_at INTEGER)');

  Future<void> saveCategory(String category, List<Movie> movies) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('category_cache', where: 'category = ?', whereArgs: [category]);
      final batch = txn.batch();
      for (var i = 0; i < movies.length; i++) {
        batch.insert('category_cache', {
          'category': category,
          'idx': i,
          'data': jsonEncode(movies[i].toJson()),
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Movie>> getCategory(String category) async {
    final db = await _database;
    final rows = await db.query('category_cache',
        where: 'category = ?', whereArgs: [category], orderBy: 'idx');
    return rows
        .map((r) => Movie.fromJson(jsonDecode(r['data'] as String) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveMovie(Movie m) async {
    final db = await _database;
    await db.insert('movie_cache', {'id': m.id, 'data': jsonEncode(m.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Movie?> getMovie(int id) async {
    final db = await _database;
    final rows = await db.query('movie_cache', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Movie.fromJson(jsonDecode(rows.first['data'] as String) as Map<String, dynamic>);
  }

  Future<List<WatchItem>> getWatchlist() async {
    final db = await _database;
    final rows = await db.query('watchlist', orderBy: 'added_at DESC');
    return rows
        .map((r) => WatchItem(
              movie: Movie.fromJson(jsonDecode(r['data'] as String) as Map<String, dynamic>),
              watched: (r['watched'] as int) == 1,
              myRating: (r['my_rating'] as num).toDouble(),
              addedAt: r['added_at'] as int,
            ))
        .toList();
  }

  Future<void> upsertWatch(WatchItem i) async {
    final db = await _database;
    await db.insert(
        'watchlist',
        {
          'id': i.movie.id,
          'data': jsonEncode(i.movie.toJson()),
          'watched': i.watched ? 1 : 0,
          'my_rating': i.myRating,
          'added_at': i.addedAt,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteWatch(int id) async {
    final db = await _database;
    await db.delete('watchlist', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Phim tu them (CRUD) ----------

  CustomEntry _toEntry(Map<String, Object?> r) => CustomEntry(
        Movie.fromJson(jsonDecode(r['data'] as String) as Map<String, dynamic>),
        (r['updated_at'] as num).toInt(),
      );

  Future<List<CustomEntry>> getCustomMovies() async {
    final db = await _database;
    final rows = await db.query('custom_movies', orderBy: 'updated_at DESC');
    return rows.map(_toEntry).toList();
  }

  Future<CustomEntry?> getCustomMovie(int id) async {
    final db = await _database;
    final rows = await db.query('custom_movies', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _toEntry(rows.first);
  }

  Future<void> upsertCustom(CustomEntry e) async {
    final db = await _database;
    await db.insert(
        'custom_movies',
        {
          'id': e.movie.id,
          'data': jsonEncode(e.movie.toJson()),
          'updated_at': e.updatedAt,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCustom(int id) async {
    final db = await _database;
    await db.delete('custom_movies', where: 'id = ?', whereArgs: [id]);
  }

  /// Khi sua phim tu them, cap nhat ca ban sao dang nam trong watchlist.
  Future<void> updateWatchMovie(Movie m) async {
    final db = await _database;
    await db.update('watchlist', {'data': jsonEncode(m.toJson())},
        where: 'id = ?', whereArgs: [m.id]);
  }
}
