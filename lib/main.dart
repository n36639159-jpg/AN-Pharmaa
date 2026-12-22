import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = DrugStore();
  await store.init();
  runApp(ANPharmaApp(store: store));
}

class Drug {
  final int? id;
  final String genericName;
  final String brandName;
  final String strength;
  final String dosageForm;
  final String company;
  final String status;

  Drug({
    this.id,
    required this.genericName,
    required this.brandName,
    required this.strength,
    required this.dosageForm,
    required this.company,
    required this.status,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'generic_name': genericName,
    'brand_name': brandName,
    'strength': strength,
    'dosage_form': dosageForm,
    'company': company,
    'status': status,
  };

  factory Drug.fromMap(Map<String, Object?> m) => Drug(
    id: m['id'] as int?,
    genericName: m['generic_name'] as String,
    brandName: m['brand_name'] as String,
    strength: m['strength'] as String? ?? '',
    dosageForm: m['dosage_form'] as String? ?? '',
    company: m['company'] as String? ?? '',
    status: m['status'] as String? ?? 'draft',
  );
}

class DrugStore {
  Database? _db;

  Future<void> init() async {
    final path = p.join(await getDatabasesPath(), 'an_pharma.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE drugs(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          generic_name TEXT NOT NULL,
          brand_name TEXT NOT NULL,
          strength TEXT,
          dosage_form TEXT,
          company TEXT,
          status TEXT NOT NULL DEFAULT 'draft'
        )
      ''');
      await db.insert('drugs', {
        'generic_name': 'Paracetamol',
        'brand_name': 'Example brand — illustrative',
        'strength': '500 mg',
        'dosage_form': 'Tablet',
        'company': 'Not verified',
        'status': 'draft'
      });
    });
  }

  Future<List<Drug>> search(String query) async {
    final rows = await _db!.query(
      'drugs',
      where: 'generic_name LIKE ? OR brand_name LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'generic_name COLLATE NOCASE',
    );
    return rows.map(Drug.fromMap).toList();
  }

  Future<void> add(Drug drug) async {
    await _db!.insert('drugs', drug.toMap());
  }
}

class ANPharmaApp extends StatelessWidget {
  final DrugStore store;
  const ANPharmaApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AN Pharma',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF287BA4),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7FAFC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF174C70),
          centerTitle: false,
        ),
      ),
      home: HomePage(store: store),
    );
  }
}

class HomePage extends StatefulWidget {
  final DrugStore store;
  const HomePage({super.key, required this.store});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  String query = '';
  List<Drug> results = [];

  Future<void> refresh() async {
    results = await widget.store.search(query);
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('AN PHARMA', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          Text('AHMED NAJIB • PROFESSIONAL REFERENCE', style: TextStyle(fontSize: 9, color: Colors.blueGrey)),
        ]),
        actions: [
          IconButton(onPressed: () => setState(() => tab = 2), icon: const Icon(Icons.admin_panel_settings_outlined)),
        ],
      ),
      body: IndexedStack(
        index: tab,
        children: [
          _home(),
          _drugs(),
          AddDrugPage(store: widget.store, onSaved: refresh),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'الأدوية'),
          NavigationDestination(icon: Icon(Icons.add_box_outlined), selectedIcon: Icon(Icons.add_box), label: 'إضافة دواء'),
        ],
      ),
    );
  }

  Widget _home() => ListView(padding: const EdgeInsets.all(18), children: [
    Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFF174C70), Color(0xFF287BA4)]),
      ),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('مرجعك الصيدلاني الشامل', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Text('بحث دوائي ثنائي اللغة، مع دعم العمل دون إنترنت.', style: TextStyle(color: Colors.white70)),
      ]),
    ),
    const SizedBox(height: 18),
    const Text('الوصول السريع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
    const SizedBox(height: 10),
    _quickCard(Icons.search, 'البحث عن دواء', 'الاسم التجاري أو العلمي', () => setState(() => tab = 1)),
    _quickCard(Icons.add_circle_outline, 'إضافة منتج', 'إدخال صنف دوائي جديد', () => setState(() => tab = 2)),
    _quickCard(Icons.cloud_off_outlined, 'وضع عدم الاتصال', 'قاعدة محلية على الجهاز', () {}),
    const SizedBox(height: 16),
    const Card(child: Padding(
      padding: EdgeInsets.all(14),
      child: Text('تنبيه: البيانات الحالية تجريبية. لا تستخدمها لاتخاذ قرار علاجي. الجرعات والمعلومات السريرية ستضاف بعد توثيقها ومراجعتها.', style: TextStyle(fontSize: 13)),
    )),
  ]);

  Widget _quickCard(IconData icon, String title, String subtitle, VoidCallback onTap) =>
    Card(child: ListTile(leading: Icon(icon, color: const Color(0xFF287BA4)), title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right), onTap: onTap));

  Widget _drugs() => Column(children: [
    Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'ابحث بالاسم التجاري أو العلمي',
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
        onChanged: (v) { query = v; refresh(); },
      ),
    ),
    Expanded(child: results.isEmpty
      ? const Center(child: Text('لا توجد نتائج. أضف منتجاً جديداً للبدء.'))
      : ListView.builder(
          itemCount: results.length,
          itemBuilder: (_, i) {
            final d = results[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.medication_outlined)),
                title: Text(d.brandName),
                subtitle: Text('${d.genericName} • ${d.strength} • ${d.dosageForm}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showDialog(context: context, builder: (_) => AlertDialog(
                  title: Text(d.brandName),
                  content: Text('المادة الفعالة: ${d.genericName}\\nالتركيز: ${d.strength}\\nالشركة: ${d.company}\\nالحالة: ${d.status}\\n\\nلا توجد معلومات جرعات معتمدة في هذا النموذج.'),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق'))],
                )),
              ),
            );
          },
        )),
  ]);
}

class AddDrugPage extends StatefulWidget {
  final DrugStore store;
  final VoidCallback onSaved;
  const AddDrugPage({super.key, required this.store, required this.onSaved});

  @override
  State<AddDrugPage> createState() => _AddDrugPageState();
}

class _AddDrugPageState extends State<AddDrugPage> {
  final formKey = GlobalKey<FormState>();
  final generic = TextEditingController();
  final brand = TextEditingController();
  final strength = TextEditingController();
  final company = TextEditingController();
  String dosageForm = 'Tablet';

  @override
  void dispose() {
    generic.dispose(); brand.dispose(); strength.dispose(); company.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: formKey,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('إضافة منتج دوائي', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('يتم حفظ السجل محلياً كمسودة في هذه النسخة الأولية.', style: TextStyle(color: Colors.blueGrey)),
      const SizedBox(height: 18),
      _field(generic, 'الاسم العلمي / المادة الفعالة'),
      _field(brand, 'الاسم التجاري'),
      _field(strength, 'التركيز (مثال: 500 mg)'),
      _field(company, 'الشركة المصنعة'),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        value: dosageForm,
        decoration: const InputDecoration(labelText: 'الشكل الصيدلاني', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: 'Tablet', child: Text('أقراص')),
          DropdownMenuItem(value: 'Capsule', child: Text('كبسولات')),
          DropdownMenuItem(value: 'Syrup', child: Text('شراب')),
          DropdownMenuItem(value: 'Injection', child: Text('حقن')),
          DropdownMenuItem(value: 'Cream', child: Text('كريم')),
          DropdownMenuItem(value: 'Drops', child: Text('قطرات')),
          DropdownMenuItem(value: 'Other', child: Text('أخرى')),
        ],
        onChanged: (v) => setState(() => dosageForm = v ?? 'Tablet'),
      ),
      const SizedBox(height: 18),
      FilledButton.icon(
        icon: const Icon(Icons.save_outlined),
        label: const Text('حفظ كمسودة على الجهاز'),
        onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          await widget.store.add(Drug(
            genericName: generic.text.trim(),
            brandName: brand.text.trim(),
            strength: strength.text.trim(),
            dosageForm: dosageForm,
            company: company.text.trim(),
            status: 'draft',
          ));
          widget.onSaved();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ المسودة على هذا الجهاز.')));
          generic.clear(); brand.clear(); strength.clear(); company.clear();
        },
      ),
    ]),
  );

  Widget _field(TextEditingController c, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: c,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), filled: true, fillColor: Colors.white),
      validator: (v) => (v == null || v.trim().isEmpty) ? 'هذا الحقل مطلوب' : null,
    ),
  );
}
