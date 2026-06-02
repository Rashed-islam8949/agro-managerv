import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/db_helper.dart';

class BackupHelper {
  static final DbHelper _dbHelper = DbHelper();

  /// Backup the SQLite database and share it using native share sheet
  static Future<bool> exportBackup() async {
    try {
      // 1. Flush any pending transactions by closing db momentarily
      await _dbHelper.closeDb();

      // 2. Fetch the active database path
      final dbPath = await _dbHelper.getDatabasePath();
      final originalFile = File(dbPath);

      if (!await originalFile.exists()) return false;

      // 3. Create a temporary backup file in app cache directory
      final tempDir = await getTemporaryDirectory();
      final backupPath = join(tempDir.path, 'AgroManager_Backup_${DateTime.now().millisecondsSinceEpoch}.db');
      
      // Copy db to backup path
      await originalFile.copy(backupPath);
      final backupFile = File(backupPath);

      // 4. Trigger Native Sharing Sheet
      final xFile = XFile(backupPath);
      await Share.shareXFiles([xFile], subject: 'Agro Manager Local Backup');
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Restore the SQLite database from a selected database backup file path
  static Future<bool> restoreBackup(String selectedFilePath) async {
    try {
      // 1. Verify if selected file is a valid database
      final backupFile = File(selectedFilePath);
      if (!await backupFile.exists()) return false;

      // 2. Close active database connection to prevent write conflicts
      await _dbHelper.closeDb();

      // 3. Find the destination database path
      final dbPath = await _dbHelper.getDatabasePath();
      final originalFile = File(dbPath);

      // 4. Overwrite original database with the backup database
      await backupFile.copy(dbPath);

      // 5. Trigger database re-initialization
      await _dbHelper.database;

      return true;
    } catch (e) {
      return false;
    }
  }
}
