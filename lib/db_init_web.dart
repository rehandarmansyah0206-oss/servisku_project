import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web (Chrome/Edge) memakai SQLite WebAssembly.
void initDatabase() {
  databaseFactory = databaseFactoryFfiWebNoWebWorker;
}
