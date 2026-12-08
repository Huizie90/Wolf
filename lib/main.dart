import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import 'firebase_options.dart';

const forest = Color(0xFF173D32);
const leaf = Color(0xFF5C8B62);
const paper = Color(0xFFF4F5EF);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Anoniem account zodat meldingen veilig aan een Firebase-gebruiker gekoppeld zijn.
  try {
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  } catch (_) {
    // De app blijft bruikbaar (kaart bekijken); melden probeert opnieuw in te loggen.
  }
  runApp(const WolfSpotApp());
}

class WolfSpotApp extends StatelessWidget {
  const WolfSpotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wolf Spot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: paper,
        colorScheme: ColorScheme.fromSeed(seedColor: forest),
        appBarTheme: const AppBarTheme(
          backgroundColor: forest,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  LatLng? myLocation;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return;
      final p = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => myLocation = LatLng(p.latitude, p.longitude));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      MapPage(myLocation: myLocation),
      const ReportPage(),
      const InfoPage(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(children: const [
          Icon(Icons.pets, size: 25),
          SizedBox(width: 10),
          Text('WOLF SPOT', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Mijn locatie',
            onPressed: _locate,
            icon: const Icon(Icons.my_location),
          )
        ],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Kaart'),
          NavigationDestination(icon: Icon(Icons.add_a_photo_outlined), label: 'Melden'),
          NavigationDestination(icon: Icon(Icons.notifications_active_outlined), label: 'Info'),
        ],
      ),
    );
  }
}

class MapPage extends StatefulWidget {
  final LatLng? myLocation;
  const MapPage({super.key, required this.myLocation});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Elke minuut opnieuw tekenen, zodat verlopen meldingen direct van de kaart verdwijnen.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myLocation = widget.myLocation;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('publicReports')
          .orderBy('publishedAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        final markers = <Marker>[];
        if (myLocation != null) {
          markers.add(Marker(
            point: myLocation!,
            width: 36, height: 36,
            child: const Icon(Icons.my_location, color: Colors.blue, size: 30),
          ));
        }
        for (final doc in snapshot.data?.docs ?? []) {
          final data = doc.data();
          // Alleen meldingen die nog niet verlopen zijn (3 uur na publicatie).
          DateTime? expires;
          if (data['expiresAt'] is Timestamp) {
            expires = (data['expiresAt'] as Timestamp).toDate();
          } else if (data['publishedAt'] is Timestamp) {
            expires = (data['publishedAt'] as Timestamp).toDate().add(const Duration(hours: 3));
          }
          if (expires == null || !expires.isAfter(DateTime.now())) continue;
          final lat = data['mapLatitude'];
          final lng = data['mapLongitude'];
          if (lat is num && lng is num) {
            markers.add(Marker(
              point: LatLng(lat.toDouble(), lng.toDouble()),
              width: 44, height: 54,
              child: GestureDetector(
                onTap: () => showModalBottomSheet(
                  context: context,
                  builder: (_) => Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Geverifieerde wolvenwaarneming', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text('Gemeld: ${_date(data['publishedAt'])}'),
                      const SizedBox(height: 8),
                      const Text('De kaart toont bewust een globale locatie om verstoring van dieren te voorkomen.'),
                    ]),
                  ),
                ),
                child: const Icon(Icons.location_on, color: forest, size: 42),
              ),
            ));
          }
        }
        return Stack(children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: myLocation ?? const LatLng(52.1326, 5.2913),
              initialZoom: 7.2,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'nl.wolfspot.app',
              ),
              MarkerLayer(markers: markers),
            ],
          ),
          Positioned(
            left: 16, right: 16, top: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: const [
                  Icon(Icons.verified_user, color: leaf),
                  SizedBox(width: 10),
                  Expanded(child: Text('Alle meldingen zijn door een beheerder goedgekeurd en blijven 3 uur op de kaart.')),
                ]),
              ),
            ),
          ),
          if (snapshot.hasError)
            const Positioned(bottom: 12, left: 12, right: 12,
              child: Card(child: Padding(padding: EdgeInsets.all(12), child: Text('Kaartmeldingen konden niet worden geladen. Controleer de Firebase-configuratie.')))),
        ]);
      },
    );
  }
}

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});
  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  XFile? photo;
  Position? position;
  bool busy = false;
  final picker = ImagePicker();

  Future<void> _takePhoto() async {
    final result = await picker.pickImage(source: ImageSource.camera, imageQuality: 82);
    if (result != null && mounted) setState(() => photo = result);
  }

  Future<void> _getLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) throw Exception('Schakel GPS in.');
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw Exception('Locatietoestemming is nodig om een waarneming te melden.');
    }
    position = await Geolocator.getCurrentPosition();
  }

  Future<void> _submit() async {
    if (photo == null) {
      _message('Maak eerst een foto op de locatie van de waarneming.');
      return;
    }
    setState(() => busy = true);
    try {
      final auth = FirebaseAuth.instance;
      if (auth.currentUser == null) await auth.signInAnonymously();
      final uid = auth.currentUser!.uid;
      await _getLocation();
      final id = FirebaseFirestore.instance.collection('reports').doc().id;
      final ref = FirebaseStorage.instance.ref('report-photos/$id.jpg');
      await ref.putFile(File(photo!.path));
      final url = await ref.getDownloadURL();
      await FirebaseFirestore.instance.collection('reports').doc(id).set({
        'photoUrl': url,
        'latitude': position!.latitude,
        'longitude': position!.longitude,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
        'submittedBy': uid,
      });
      if (mounted) {
        setState(() { photo = null; });
        _message('Bedankt! Je melding is ontvangen en wacht op verificatie.');
      }
    } catch (e) {
      _message('Melden mislukt: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Wolf gezien?', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: forest)),
      const SizedBox(height: 8),
      const Text('Maak ter plaatse een duidelijke foto. Wolf Spot voegt de GPS-locatie automatisch toe.'),
      const SizedBox(height: 20),
      GestureDetector(
        onTap: _takePhoto,
        child: Container(
          height: 230,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: leaf)),
          child: photo == null
              ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.add_a_photo, size: 48, color: forest),
                  SizedBox(height: 12),
                  Text('Maak verplichte foto', style: TextStyle(fontWeight: FontWeight.bold)),
                ])
              : ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.file(File(photo!.path), fit: BoxFit.cover)),
        ),
      ),
      const SizedBox(height: 16),
      const Card(child: Padding(padding: EdgeInsets.all(14), child: Row(children: [
        Icon(Icons.gps_fixed, color: leaf), SizedBox(width: 10),
        Expanded(child: Text('GPS-locatie wordt bij het verzenden automatisch vastgelegd.')),
      ]))),
      const SizedBox(height: 18),
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: forest, padding: const EdgeInsets.all(16)),
        onPressed: busy ? null : _submit,
        icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send),
        label: Text(busy ? 'Bezig met verzenden...' : 'Waarneming versturen'),
      ),
      const SizedBox(height: 12),
      const Text('Je melding is niet direct openbaar. Een beheerder controleert eerst de foto en locatie. Na goedkeuring wordt de melding na 30 minuten gepubliceerd.', style: TextStyle(color: Colors.black54)),
    ]);
  }
}

class InfoPage extends StatelessWidget {
  const InfoPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: const [
    Text('Wolf Spot meldingen', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: forest)),
    SizedBox(height: 12),
    Card(child: ListTile(leading: Icon(Icons.verified, color: leaf), title: Text('Eerst verifiëren'), subtitle: Text('Een beheerder beoordeelt iedere melding.'))),
    Card(child: ListTile(leading: Icon(Icons.timer, color: leaf), title: Text('30 minuten wachttijd'), subtitle: Text('Na goedkeuring wordt een melding niet eerder dan 30 minuten later zichtbaar.'))),
    Card(child: ListTile(leading: Icon(Icons.shield, color: leaf), title: Text('Bescherm de wolf'), subtitle: Text('De openbare kaart toont een globale locatie, niet de exacte GPS-coördinaten.'))),
    Card(child: ListTile(leading: Icon(Icons.notifications_active, color: leaf), title: Text('Afstandswaarschuwingen'), subtitle: Text('Pushmeldingen op basis van afstand worden in de volgende bouwstap gekoppeld aan gebruikersvoorkeuren.'))),
  ]);
}

String _date(dynamic value) {
  if (value is Timestamp) return value.toDate().toLocal().toString();
  return 'onbekend';
}
