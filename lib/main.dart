import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const ListUserDataPage(),
    );
  }
}

class UserModel {
  int? id;
  String nama;
  int umur;

  UserModel({this.id, required this.nama, required this.umur});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'umur': umur,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      nama: map['nama'],
      umur: map['umur'],
    );
  }
}

class DbHelper {
  static Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await initDb();
    return _db!;
  }

  initDb() async {
    String path = p.join(await getDatabasesPath(), 'user_database.db');
    return await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute(
          'CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT, umur INTEGER)');
    });
  }

  Future<int> insertUser(UserModel user) async {
    Database dbClient = await db;
    return await dbClient.insert('users', user.toMap());
  }

  Future<List<UserModel>> getUsers() async {
    Database dbClient = await db;
    List<Map<String, dynamic>> maps = await dbClient.query('users');
    return List.generate(maps.length, (i) {
      return UserModel.fromMap(maps[i]);
    });
  }

  Future<int> updateUser(UserModel user) async {
    Database dbClient = await db;
    return await dbClient.update('users', user.toMap(),
        where: 'id = ?', whereArgs: [user.id]);
  }

  Future<int> deleteUser(int id) async {
    Database dbClient = await db;
    return await dbClient.delete('users', where: 'id = ?', whereArgs: [id]);
  }
}

class ListUserDataPage extends StatefulWidget {
  const ListUserDataPage({super.key});

  @override
  State<ListUserDataPage> createState() => _ListUserDataPageState();
}

class _ListUserDataPageState extends State<ListUserDataPage> {
  List<UserModel> userList = [];
  final nameController = TextEditingController();
  final ageController = TextEditingController();
  final DbHelper dbHelper = DbHelper();

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() async {
    final data = await dbHelper.getUsers();
    setState(() {
      userList = data;
    });
  }

  void save(int? id) async {
    if (id == 0) {
      await dbHelper.insertUser(UserModel(
        nama: nameController.text,
        umur: int.parse(ageController.text),
      ));
    } else {
      await dbHelper.updateUser(UserModel(
        id: id,
        nama: nameController.text,
        umur: int.parse(ageController.text),
      ));
    }
    _refreshData();
    Navigator.pop(context);
  }

  void delete(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("konfirmasi hapus"),
        content: const Text("apakah Anda yakin ingin menghapus data ini?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("batal"),
          ),
          TextButton(
            onPressed: () async {
              await dbHelper.deleteUser(id);
              _refreshData();
              Navigator.pop(context);
            },
            child: const Text("hapus"),
          ),
        ],
      ),
    );
  }

  void form(int? id) {
    if (id != 0) {
      var user = userList.firstWhere((element) => element.id == id);
      nameController.text = user.nama;
      ageController.text = user.umur.toString();
    } else {
      nameController.clear();
      ageController.clear();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          top: 20,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 50,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(hintText: "nama"),
            ),
            TextField(
              controller: ageController,
              decoration: const InputDecoration(hintText: "umur"),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => save(id),
              child: Text(id == 0 ? "tambah" : "perbaharui"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("user list"),
      ),
      body: ListView.builder(
        itemCount: userList.length,
        itemBuilder: (context, index) {
          var user = userList[index];
          return ListTile(
            title: Text(user.nama),
            subtitle: Text("${user.umur} tahun"),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => form(user.id),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => delete(user.id!),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => form(0),
        child: const Icon(Icons.add),
      ),
    );
  }
}