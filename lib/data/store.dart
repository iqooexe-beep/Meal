import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class Store {
  Store._();
  static final instance = Store._();
  late Database db;
  Future<void> init() async {
    final path = p.join(await getDatabasesPath(), 'mms_database.db');
    db = await openDatabase(path, version: 3, onCreate: (d, v) async {
      await d.execute('CREATE TABLE members(id INTEGER PRIMARY KEY AUTOINCREMENT, month_key TEXT NOT NULL, name TEXT NOT NULL)');
      await d.execute("CREATE TABLE entries(id INTEGER PRIMARY KEY AUTOINCREMENT, month_key TEXT NOT NULL, kind TEXT NOT NULL, member_id INTEGER, title TEXT NOT NULL, amount REAL NOT NULL, date TEXT NOT NULL, purchaser TEXT NOT NULL DEFAULT '')");
      await d.execute('CREATE INDEX idx_entries_month ON entries(month_key)');
    }, onUpgrade: (d, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await d.execute('CREATE INDEX IF NOT EXISTS idx_members_month ON members(month_key)');
        await d.execute('CREATE INDEX IF NOT EXISTS idx_entries_member_kind ON entries(member_id,kind)');
      }
      if (oldVersion < 3) { await d.execute("ALTER TABLE entries ADD COLUMN purchaser TEXT NOT NULL DEFAULT ''"); }
    });
  }
  Future<List<Map<String,dynamic>>> members(String m) => db.query('members', where:'month_key=?', whereArgs:[m], orderBy:'name COLLATE NOCASE');
  Future<List<Map<String,dynamic>>> entries(String m, [String? kind]) => db.query('entries', where: kind == null ? 'month_key=?' : 'month_key=? AND kind=?', whereArgs: kind == null ? [m] : [m,kind], orderBy:'date DESC,id DESC');
  Future<void> addMember(String m,String n) async { await db.insert('members', {'month_key':m,'name':n.trim()}); }
  Future<void> updateMember(int id,String name) async { await db.update('members', {'name':name.trim()}, where:'id=?', whereArgs:[id]); }
  Future<void> deleteMember(int id) async { await db.delete('entries',where:'member_id=?',whereArgs:[id]); await db.delete('members',where:'id=?',whereArgs:[id]); }
  Future<void> addEntry(String m,String kind,String title,double amount,String date,{int? memberId,String purchaser=''}) async { await db.insert('entries', {'month_key':m,'kind':kind,'member_id':memberId,'title':title.trim(),'amount':amount,'date':date,'purchaser':purchaser.trim()}); }
  Future<void> updateEntry(int id,String title,double amount,String date,{String? purchaser}) async { await db.update('entries', {'title':title.trim(),'amount':amount,'date':date,'purchaser':purchaser??''}, where:'id=?', whereArgs:[id]); }
  Future<double> memberMealTotal(String month,int memberId) async { final r=await db.rawQuery("SELECT COALESCE(SUM(amount),0) total FROM entries WHERE month_key=? AND member_id=? AND kind='meal'",[month,memberId]); return (r.first['total'] as num).toDouble(); }
  Future<void> saveMealSession(String month,String date,String session,Map<int,double> quantities) async { await db.transaction((t) async { for(final item in quantities.entries) { final existing=await t.query('entries',where:"month_key=? AND date=? AND member_id=? AND kind='meal' AND title=?",whereArgs:[month,date,item.key,session]); final legacy=existing.isEmpty?await t.query('entries',where:"month_key=? AND date=? AND member_id=? AND kind='meal' AND title='Meal'",whereArgs:[month,date,item.key]):<Map<String,Object?>>[]; if(existing.isNotEmpty) { await t.update('entries', {'amount':item.value},where:'id=?',whereArgs:[existing.first['id']]); } else if(legacy.isNotEmpty) { await t.update('entries', {'title':session,'amount':item.value},where:'id=?',whereArgs:[legacy.first['id']]); } else if(item.value>0) { await t.insert('entries', {'month_key':month,'kind':'meal','member_id':item.key,'title':session,'amount':item.value,'date':date}); } } } ); }
  Future<void> deleteEntry(int id) async { await db.delete('entries',where:'id=?',whereArgs:[id]); }
  Future<void> reset(String m) async { await db.transaction((t) async { await t.delete('entries',where:'month_key=?',whereArgs:[m]); await t.delete('members',where:'month_key=?',whereArgs:[m]); }); }
}

