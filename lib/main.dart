import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

// 🎨 CORES
const primaryColor = Color(0xFF8C2F39);
const bgColor = Color(0xFFF5EFE6);
const cardColor = Colors.white;
const textDark = Color(0xFF2E2E2E);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: bgColor,
        colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
        appBarTheme: const AppBarTheme(
          backgroundColor: bgColor,
          foregroundColor: textDark,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: primaryColor,
          thumbColor: primaryColor,
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoginPage();
        return const HomePage();
      },
    );
  }
}

// 🔐 LOGIN
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final pass = TextEditingController();

  Future login() async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.text,
      password: pass.text,
    );
  }

  Future register() async {
    await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.text,
      password: pass.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Glúten Track",
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  TextField(controller: email, decoration: const InputDecoration(hintText: "Email")),
                  const SizedBox(height: 10),
                  TextField(controller: pass, obscureText: true, decoration: const InputDecoration(hintText: "Password")),
                  const SizedBox(height: 20),
                  ElevatedButton(onPressed: login, child: const Text("Entrar")),
                  TextButton(onPressed: register, child: const Text("Criar conta")),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 🏠 HOME
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int index = 0;

  final pages = [
    const HomeTab(),
    const NewEpisodeTab(),
    const HistoryTab(),
    const AnalysisTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Glúten Track"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          )
        ],
      ),
      body: pages[index],

      // ✨ NAV COM ANIMAÇÃO
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: index,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        onTap: (i) {
          setState(() {
            index = i;
          });
        },
        items: [
          _navItem(Icons.home, "Home", 0),
          _navItem(Icons.add, "Novo", 1),
          _navItem(Icons.list, "Histórico", 2),
          _navItem(Icons.bar_chart, "Análise", 3),
        ],
      ),
    );
  }

  BottomNavigationBarItem _navItem(IconData icon, String label, int i) {
    final isSelected = index == i;

    return BottomNavigationBarItem(
      label: label,
      icon: AnimatedScale(
        scale: isSelected ? 1.2 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Icon(icon),
      ),
    );
  }
}

// 📊 HOME
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection("episodios").snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        int total = docs.length;
        int comSintomas = docs.where((d) => (d["sintoma"] ?? "").toString().isNotEmpty).length;

        double percent = total == 0 ? 0 : comSintomas / total;

        Map<String, int> contagem = {};
        for (var d in docs) {
          String comida = d["comida"] ?? "";
          String sintoma = d["sintoma"] ?? "";
          if (sintoma.isNotEmpty) {
            contagem[comida] = (contagem[comida] ?? 0) + 1;
          }
        }

        String pior = "";
        int max = 0;
        contagem.forEach((k, v) {
          if (v > max) {
            max = v;
            pior = k;
          }
        });

        return Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            children: [
              const Text("Resumo", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text("Sintomas registados"),
                    const SizedBox(height: 20),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          height: 120,
                          width: 120,
                          child: CircularProgressIndicator(
                            value: percent,
                            strokeWidth: 10,
                            backgroundColor: Colors.grey.shade300,
                            valueColor: AlwaysStoppedAnimation(primaryColor),
                          ),
                        ),
                        Text("${(percent * 100).toInt()}%"),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text("$comSintomas de $total episódios"),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              if (pior.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8E1E3),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text("⚠️ Possível trigger: $pior",
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ➕ NOVO
class NewEpisodeTab extends StatefulWidget {
  const NewEpisodeTab({super.key});

  @override
  State<NewEpisodeTab> createState() => _NewEpisodeTabState();
}

class _NewEpisodeTabState extends State<NewEpisodeTab> {
  final comidaController = TextEditingController();

  String tipo = "Almoço";
  String estadoGluten = "Isento";
  double intensidade = 5;
  String sintomaSelecionado = "";

  Future save() async {
    await FirebaseFirestore.instance.collection("episodios").add({
      "comida": comidaController.text,
      "tipo": tipo,
      "sintoma": sintomaSelecionado,
      "estadoGluten": estadoGluten,
      "intensidade": intensidade,
      "timestamp": Timestamp.now(),
    });

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Guardado!")));
  }

  Widget section(String title, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        child,
        const SizedBox(height: 25),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        children: [

          section("Comida",
            TextField(
              controller: comidaController,
              decoration: const InputDecoration(hintText: "Ex: Frango grelhado"),
            ),
          ),

          section("Tipo",
            DropdownButtonFormField(
              decoration: const InputDecoration(),
              value: tipo,
              items: ["Peq almoço", "Almoço", "Jantar", "Lanche"]
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => tipo = v!),
            ),
          ),

          section("Glúten",
            DropdownButtonFormField(
              decoration: const InputDecoration(),
              value: estadoGluten,
              items: ["Isento", "Contaminação cruzada", "Com glúten"]
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => estadoGluten = v!),
            ),
          ),

          section("Sintoma",
            DropdownButtonFormField(
              decoration: const InputDecoration(),
              hint: const Text("Selecionar"),
              items: ["Dor abdominal", "Inchaço", "Diarreia"]
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) => setState(() => sintomaSelecionado = v!),
            ),
          ),

          section("Intensidade",
            Column(
              children: [
                Slider(
                  value: intensidade,
                  min: 0,
                  max: 10,
                  divisions: 10,
                  onChanged: (v) => setState(() => intensidade = v),
                ),
                Text("Nível: ${intensidade.toInt()}"),
              ],
            ),
          ),

          ElevatedButton(
            onPressed: save,
            child: const Text("Guardar"),
          ),
        ],
      ),
    );
  }
}

// HISTÓRICO
class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection("episodios")
          .orderBy("timestamp", descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          children: snapshot.data!.docs.map((doc) {
            final d = doc.data();
            return ListTile(
              title: Text(d["comida"] ?? ""),
              subtitle: Text("${d["sintoma"]}"),
              trailing: Text("${d["intensidade"]}"),
            );
          }).toList(),
        );
      },
    );
  }
}

// ANÁLISE
class AnalysisTab extends StatefulWidget {
  const AnalysisTab({super.key});

  @override
  State<AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends State<AnalysisTab> {
  double filtro = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        const Text("Filtrar intensidade"),
        Slider(
          value: filtro,
          min: 0,
          max: 10,
          onChanged: (v) => setState(() => filtro = v),
        ),
        Expanded(
          child: StreamBuilder(
            stream: FirebaseFirestore.instance.collection("episodios").snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data!.docs.where((d) {
                final i = (d["intensidade"] ?? 0).toDouble();
                return i >= filtro;
              }).toList();

              return ListView(
                children: docs.map((d) {
                  return ListTile(
                    title: Text("${d["comida"]} → ${d["intensidade"]}"),
                  );
                }).toList(),
              );
            },
          ),
        )
      ],
    );
  }
}