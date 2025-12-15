import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// ------------------------------
/// Supabase & Main App Entry Point
/// ------------------------------
// Initialize Supabase before running the app
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    // IMPORTANT: Replace with your actual Supabase URL and key
    url: 'https://lzmdwphknysxryhxgokq.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx6bWR3cGhrbnlzeHJ5aHhnb2txIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc0MjYzNjUyMSwiZXhwIjoyMDU4MjEyNTIxfQ.swSWSge1Ov5WZkrSOf_Hse1AXkmv8Sqj8LCGskqRoE8',
  );
  runApp(const IrrigationApp());
}

class IrrigationApp extends StatelessWidget {
  const IrrigationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Irrigation',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1b9aaa),
          brightness: Brightness.light,
        ),
        fontFamily: 'Montserrat',
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontSize: 96, fontWeight: FontWeight.w300),
          displayMedium: TextStyle(fontSize: 60, fontWeight: FontWeight.w300),
          displaySmall: TextStyle(fontSize: 48, fontWeight: FontWeight.w400),
          headlineLarge: TextStyle(fontSize: 34, fontWeight: FontWeight.w400),
          headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
          headlineSmall: TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
          titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
          bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
          bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        ),
      ),
      routes: {
        '/': (_) => const SplashScreen(),
        '/home': (_) => const HomeScreen(),
        '/settings': (_) => const SettingsScreen(),
        '/about': (_) => const AboutScreen(),
        // NEW ROUTE: AI Chat Screen
        '/chat': (_) => const AiChatScreen(),
      },
    );
  }
}

/// ------------------------------
/// Splash Screen
/// ------------------------------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..forward();

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFb3e5fc), Color(0xFF81d4fa)],
          ),
        ),
        child: FadeTransition(
          opacity: _animation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.water_drop,
                  size: 96,
                  color: Theme.of(context).colorScheme.onPrimaryContainer),
              const SizedBox(height: 16),
              Text('Smart Irrigation System',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium!
                      .copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer)),
              const SizedBox(height: 8),
              Text('Automate • Save Water • Grow Better',
                  style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onPrimaryContainer
                          .withOpacity(0.8))),
            ],
          ),
        ),
      ),
    );
  }
}

/// ------------------------------
/// Home Screen
/// ------------------------------
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PumpApi pumpApi = PumpApi();
  final SensorApi sensorApi = SensorApi();
  final WeatherService weather = WeatherService();

  String pump1Status = 'OFF';
  String pump2Status = 'OFF';
  String pumpType = 'AUTO'; // 'MANUAL' or 'AUTO'
  int soilMoisture = 0; // %
  bool isLoading = false;

  Map<String, dynamic>? currentWeather; // temp, humidity, description
  List<Map<String, dynamic>> forecast = []; // list of {dt, temp, description}

  @override
  void initState() {
    super.initState();
    _refreshAll();
    // optional: refresh sensor data periodically
    Timer.periodic(const Duration(seconds: 30), (_) => _fetchSensors());
  }

  Future<void> _refreshAll() async {
    setState(() => isLoading = true);
    await Future.wait([
      _fetchSensors(),
      _fetchWeather(),
    ]);
    setState(() => isLoading = false);
  }

  Future<void> _fetchSensors() async {
    try {
      final data = await sensorApi.getStatus();
      setState(() {
        pump1Status = data.pump1Mode;
        pump2Status = data.pump2Mode;
        pumpType = data.type;
        soilMoisture = data.soilMoisture;
      });
    } catch (e) {
      debugPrint('Sensor fetch error: $e');
    }
  }

  Future<void> _fetchWeather() async {
    try {
      final cw = await weather.getCurrentWeather();
      final fc = await weather.getForecast();
      setState(() {
        currentWeather = cw;
        forecast = fc;
      });
    } catch (e) {
      debugPrint('Weather fetch error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Weather API error')),
        );
      }
    }
  }

  // Updated method to set pump mode
  Future<void> _setPump(String type, String pump1, String pump2) async {
    setState(() => isLoading = true);
    try {
      await pumpApi.setPumpStatus(type, pump1, pump2);
      await _fetchSensors(); // Refresh UI after successful command
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pump status updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update pump: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Irrigation'),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _StatusRow(
                soilMoisture: soilMoisture,
                weather: currentWeather,
              ),
              const SizedBox(height: 12),
              _PumpStatusCard(
                pump1Status: pump1Status,
                pump2Status: pump2Status,
                pumpType: pumpType,
              ),
              const SizedBox(height: 12),
              _PumpControls(
                mode: pumpType,
                isBusy: isLoading,
                onOn: () => _setPump('manual', 'on', 'on'),
                onOff: () => _setPump('manual', 'off', 'off'),
                onAuto: () => _setPump('auto', 'off', 'off'),
              ),
              const SizedBox(height: 16),
              _WeatherCard(
                current: currentWeather,
                forecast: forecast,
                onRetry: _fetchWeather,
              ),
              const SizedBox(height: 16),
              _ActionGrid(onQuickActions: (String action) async {
                if (action == 'refresh') {
                  await _refreshAll();
                } else if (action == 'calibrate') {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Calibrating sensor...')),
                    );
                  }
                }
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final int soilMoisture;
  final Map<String, dynamic>? weather;
  const _StatusRow({
    required this.soilMoisture,
    required this.weather,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _InfoCard(
            icon: Icons.grass_rounded,
            title: 'Soil Moisture',
            value: '$soilMoisture%',
            color: _getMoistureColor(soilMoisture),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _InfoCard(
            icon: Icons.thermostat_rounded,
            title: 'Temp',
            value: weather == null ? '—' : '${weather!['temperature']}°C',
            color: Theme.of(context).colorScheme.primaryContainer,
          ),
        ),
      ],
    );
  }

  Color _getMoistureColor(int moisture) {
    if (moisture > 70) return Colors.blue.shade200;
    if (moisture > 40) return Colors.green.shade200;
    return Colors.orange.shade200;
  }
}

class _PumpStatusCard extends StatelessWidget {
  final String pump1Status;
  final String pump2Status;
  final String pumpType;
  const _PumpStatusCard({
    required this.pump1Status,
    required this.pump2Status,
    required this.pumpType,
  });

  Color _getPumpColor(String mode) {
    if (mode == 'ON') return Colors.green.shade200;
    return Colors.red.shade200;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pump Status', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatusIndicator(
                  icon: Icons.water_drop_rounded,
                  label: 'Pump 1',
                  status: pump1Status,
                  color: _getPumpColor(pump1Status),
                ),
                _StatusIndicator(
                  icon: Icons.water_drop_rounded,
                  label: 'Pump 2',
                  status: pump2Status,
                  color: _getPumpColor(pump2Status),
                ),
                _StatusIndicator(
                  icon: Icons.auto_mode_rounded,
                  label: 'Mode',
                  status: pumpType,
                  color: pumpType == 'AUTO'
                      ? Colors.blue.shade200
                      : Colors.orange.shade200,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  final IconData icon;
  final String label;
  final String status;
  final Color color;

  const _StatusIndicator({
    required this.icon,
    required this.label,
    required this.status,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: color,
          child: Icon(icon, color: Theme.of(context).colorScheme.onPrimaryContainer),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          status,
          style: Theme.of(context).textTheme.bodyLarge!.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon,
                size: 36,
                color: Theme.of(context).colorScheme.onPrimaryContainer),
            const SizedBox(height: 16),
            Text(title,
                style: Theme.of(context).textTheme.titleSmall!.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onPrimaryContainer
                        .withOpacity(0.8))),
            const SizedBox(height: 4),
            Text(value,
                style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onPrimaryContainer)),
          ],
        ),
      ),
    );
  }
}

class _PumpControls extends StatelessWidget {
  final String mode;
  final bool isBusy;
  final VoidCallback onOn;
  final VoidCallback onOff;
  final VoidCallback onAuto;
  const _PumpControls({
    required this.mode,
    required this.isBusy,
    required this.onOn,
    required this.onOff,
    required this.onAuto,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pump Controls', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildModeButton(context, 'ON', onOn, mode == 'MANUAL'),
                _buildModeButton(context, 'OFF', onOff, mode == 'MANUAL'),
                _buildModeButton(context, 'AUTO', onAuto, mode == 'AUTO'),
              ],
            ),
            if (isBusy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(minHeight: 4),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeButton(
      BuildContext context, String label, VoidCallback onTap, bool selected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: isBusy ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(
              fontWeight: FontWeight.bold,
              color: selected
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
  final Map<String, dynamic>? current;
  final List<Map<String, dynamic>> forecast;
  final Future<void> Function() onRetry;
  const _WeatherCard(
      {required this.current, required this.forecast, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Weather & Soil Data',
                    style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                IconButton(onPressed: onRetry, icon: const Icon(Icons.refresh))
              ],
            ),
            const SizedBox(height: 16),
            if (current == null)
              const Center(child: Text('No weather data available'))
            else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(Icons.thermostat_rounded,
                      size: 60, color: Colors.amber),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Current Temperature',
                            style: Theme.of(context).textTheme.titleLarge),
                        Text('${current!['location']}',
                            style: Theme.of(context).textTheme.bodyMedium),
                        Text('As of ${current!['time']}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall!
                                .copyWith(color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                  Text('${current!['temperature']}°C',
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall!
                          .copyWith(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 24),
              Text('Hourly Forecast',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: forecast.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final f = forecast[i];
                    return _ForecastItem(
                      time: f['time'] as String,
                      temp: f['temperature'] as int,
                      soilTemp: f['soil_temp_0cm'] as int,
                    );
                  },
                ),
              )
            ]
          ],
        ),
      ),
    );
  }
}

class _WeatherDetail extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _WeatherDetail({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon,
            size: 28, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(height: 8),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleMedium!
                .copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label,
            style: Theme.of(context)
                .textTheme
                .bodySmall!
                .copyWith(color: Colors.grey)),
      ],
    );
  }
}

class _ForecastItem extends StatelessWidget {
  final String time;
  final int temp;
  final int soilTemp;
  const _ForecastItem({
    required this.time,
    required this.temp,
    required this.soilTemp,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(time, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 8),
          Icon(Icons.thermostat_rounded,
              size: 28, color: Colors.red.shade400),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('$temp°C',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall!
                    .copyWith(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 8),
          Icon(Icons.layers_rounded, size: 0, color: Colors.brown.shade400),
          Text('$soilTemp°C',
              style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  final Future<void> Function(String) onQuickActions;
  const _ActionGrid({required this.onQuickActions});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 1.2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        children: [
          _ActionTile(
              icon: Icons.sensors_rounded,
              label: 'Refresh',
              onTap: () => onQuickActions('refresh')),
          _ActionTile(
              icon: Icons.tune_rounded,
              label: 'Calibrate',
              onTap: () => onQuickActions('calibrate')),
          // NEW: AI Chat Tile
          _ActionTile(
              icon: Icons.chat_rounded,
              label: 'AI Chat',
              onTap: () => Navigator.pushNamed(context, '/chat')),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 36, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(label, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}

/// ------------------------------
/// Settings & About
/// ------------------------------
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController baseUrlCtrl = TextEditingController(text: 'N/A');
  final TextEditingController latitudeCtrl = TextEditingController(text: WeatherService.latitude.toString());
  final TextEditingController longitudeCtrl = TextEditingController(text: WeatherService.longitude.toString());

  @override
  void dispose() {
    baseUrlCtrl.dispose();
    latitudeCtrl.dispose();
    longitudeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Supabase Configuration',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'The Supabase URL and key are set in the main.dart file.',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
          Text('Weather Location',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          TextField(
            controller: latitudeCtrl,
            decoration: const InputDecoration(
              labelText: 'Latitude (e.g., 52.52)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            onChanged: (v) => WeatherService.latitude = double.tryParse(v) ?? 0,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: longitudeCtrl,
            decoration: const InputDecoration(
              labelText: 'Longitude (e.g., 13.41)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            onChanged: (v) => WeatherService.longitude = double.tryParse(v) ?? 0,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings saved (in-memory)'))),
            child: const Text('Save'),
          )
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About Project')),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'This is a college project: IoT-based Smart Irrigation System using ESP32, sensors, and a Flutter mobile app.\n\n'
              'Features: Pump ON/OFF/AUTO control, live soil moisture, and weather forecast via Open-Meteo API.\n'
              'This version is integrated with Supabase for persistent data storage.',
        ),
      ),
    );
  }
}

/// ------------------------------
/// AI Chat Box Implementation
/// ------------------------------

// Data model for a single chat message
class ChatMessage {
  final String text;
  final bool isUser; // true for user, false for AI
  ChatMessage({required this.text, required this.isUser});
}

// AI Service to connect to the external Gemini API (your "collab" environment)
class AiService {
  // Use gemini-2.5-flash-preview-05-20 for general chat
  static const String _model = 'gemini-2.5-flash-preview-05-20';
  // IMPORTANT: Placeholder apiKey - in a real app, this should be secured.
  // The Canvas environment will automatically provide this key at runtime.
  static const String apiKey = '';
  static const String _apiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent';

  Future<String> getResponse(String prompt) async {
    final payload = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      // System instruction to guide the AI's persona
      'systemInstruction': {
        'parts': [
          {
            'text':
            'You are a helpful and knowledgeable Agricultural AI assistant specializing in smart irrigation, soil science, and crop water management. Keep answers concise and actionable.'
          }
        ]
      },
      // Use Google Search tool for grounded, up-to-date information
      'tools': [
        {'google_search': {}}
      ],
    };

    try {
      final res = await http.post(
        Uri.parse('$_apiUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final jsonResponse = jsonDecode(res.body);
        final text = jsonResponse['candidates'][0]['content']['parts'][0]['text'] as String?;
        return text ?? 'Error: AI response text was empty.';
      } else {
        // Handle API error
        debugPrint('AI API Error: ${res.statusCode} - ${res.body}');
        return 'Sorry, I couldn\'t connect to the AI service (Status: ${res.statusCode}).';
      }
    } catch (e) {
      // Handle network or parsing exceptions
      debugPrint('AI API Exception: $e');
      return 'An error occurred while fetching the AI response: $e';
    }
  }
}


class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final AiService _aiService = AiService();
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [
    ChatMessage(
      text: 'Hello! I am your Smart Irrigation Assistant. How can I help you manage your crops or system today?',
      isUser: false,
    ),
  ];
  bool _isSending = false;

  void _handleSubmitted(String text) async {
    if (text.isEmpty || _isSending) return;

    _controller.clear();
    final userMessage = ChatMessage(text: text, isUser: true);

    setState(() {
      _messages.insert(0, userMessage);
      _isSending = true;
    });

    try {
      final aiResponseText = await _aiService.getResponse(text);
      final aiMessage = ChatMessage(text: aiResponseText, isUser: false);
      setState(() {
        _messages.insert(0, aiMessage);
      });
    } catch (e) {
      final errorMessage = ChatMessage(text: 'Error processing request: $e', isUser: false);
      setState(() {
        _messages.insert(0, errorMessage);
      });
    } finally {
      setState(() {
        _isSending = false;
      });
    }
  }

  Widget _buildTextComposer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8.0),
      padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
      child: Row(
        children: [
          Flexible(
            child: TextField(
              controller: _controller,
              onSubmitted: _handleSubmitted,
              decoration: InputDecoration(
                  hintText: 'Ask about irrigation, soil, or crops...',
                  border: InputBorder.none,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceVariant,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  isDense: true
              ),
              maxLines: null, // Allows multiline input
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4.0),
            child: IconButton(
              icon: _isSending
                  ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.send_rounded),
              onPressed: _isSending
                  ? null
                  : () => _handleSubmitted(_controller.text),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agronomy AI Chat'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: Column(
        children: [
          Flexible(
            child: ListView.builder(
              padding: const EdgeInsets.all(8.0),
              reverse: true,
              itemCount: _messages.length,
              itemBuilder: (context, index) => _ChatMessage(
                message: _messages[index],
              ),
            ),
          ),
          const Divider(height: 1.0),
          _buildTextComposer(),
        ],
      ),
    );
  }
}

class _ChatMessage extends StatelessWidget {
  final ChatMessage message;

  const _ChatMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser)
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(Icons.psychology_rounded, size: 20, color: theme.colorScheme.onPrimaryContainer),
            ),
          const SizedBox(width: 8.0),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: isUser ? theme.colorScheme.primary : theme.colorScheme.surfaceVariant,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isUser ? 16.0 : 4.0),
                  topRight: Radius.circular(isUser ? 4.0 : 16.0),
                  bottomLeft: const Radius.circular(16.0),
                  bottomRight: const Radius.circular(16.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                message.text,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: isUser ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          if (isUser)
            CircleAvatar(
              backgroundColor: theme.colorScheme.secondaryContainer,
              child: Icon(Icons.person, size: 20, color: theme.colorScheme.onSecondaryContainer),
            ),
        ],
      ),
    );
  }
}

/// ------------------------------
/// API Layer with Supabase
/// ------------------------------
class PumpApi {
  Future<void> setPumpStatus(String type, String pump1, String pump2) async {
    try {
      await Supabase.instance.client.from('Pump status').insert([
        {
          'Type': type.toLowerCase(),
          'Pump_1': pump1.toLowerCase(),
          'Pump_2': pump2.toLowerCase(),
        }
      ]);
    } on PostgrestException catch (e) {
      throw Exception('Supabase insert failed: ${e.message}');
    } catch (e) {
      throw Exception('An unexpected error occurred: $e');
    }
  }
}

class SensorStatus {
  final String pump1Mode;
  final String pump2Mode;
  final String type;
  final int soilMoisture;
  const SensorStatus({
    required this.pump1Mode,
    required this.pump2Mode,
    required this.type,
    required this.soilMoisture,
  });
}

class SensorApi {
  Future<SensorStatus> getStatus() async {
    try {
      // Fetch the last inserted row to get the most recent status
      final response = await Supabase.instance.client
          .from('Pump status')
          .select('Pump_1, Pump_2, Type')
          .order('created_at', ascending: false)
          .limit(1)
          .single();

      final data = response as Map<String, dynamic>;

      return SensorStatus(
        pump1Mode: (data['Pump_1'] ?? 'off').toString().toUpperCase(),
        pump2Mode: (data['Pump_2'] ?? 'off').toString().toUpperCase(),
        type: (data['Type'] ?? 'auto').toString().toUpperCase(),
        // Placeholder for soil moisture
        soilMoisture: 42,
      );
    } on PostgrestException catch (e) {
      // Return a default status in case of an error
      return const SensorStatus(
          pump1Mode: 'OFF', pump2Mode: 'OFF', type: 'AUTO', soilMoisture: 42);
    } catch (e) {
      return const SensorStatus(
          pump1Mode: 'OFF', pump2Mode: 'OFF', type: 'AUTO', soilMoisture: 42);
    }
  }
}

/// ------------------------------
/// Weather service using Open-Meteo
/// ------------------------------
class WeatherService {
  static double latitude = 21.2019;
  static double longitude = 78.9684;

  Future<Map<String, dynamic>> getCurrentWeather() async {
    final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?'
            'latitude=$latitude&longitude=$longitude&'
            'daily=weather_code,rain_sum,showers_sum,sunrise&'
            'hourly=temperature_2m,soil_temperature_0cm,soil_temperature_6cm,rain&'
            'current=temperature_2m');

    final res = await http.get(url).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Weather error ${res.statusCode}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final current = json['current'] as Map<String, dynamic>;

    return {
      'location':
      '${latitude.toStringAsFixed(2)}°N, ${longitude.toStringAsFixed(2)}°E',
      'time': _formatTime(current['time'] as String),
      'temperature': (current['temperature_2m'] as num).round(),
    };
  }

  Future<List<Map<String, dynamic>>> getForecast() async {
    final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?'
            'latitude=$latitude&longitude=$longitude&'
            'daily=weather_code,rain_sum,showers_sum,sunrise&'
            'hourly=temperature_2m,soil_temperature_0cm,soil_temperature_6cm,rain&'
            'current=temperature_2m');

    final res = await http.get(url).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Forecast error ${res.statusCode}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final hourly = json['hourly'] as Map<String, dynamic>;

    final List times = hourly['time'] as List;
    final List temps = hourly['temperature_2m'] as List;
    final List soilTemps0cm = hourly['soil_temperature_0cm'] as List;
    final List soilTemps6cm = hourly['soil_temperature_6cm'] as List;
    final List rain = hourly['rain'] as List;

    return List.generate(12, (i) {
      final index = i + 1;
      return {
        'time': _formatHour(times[index] as String),
        'temperature': (temps[index] as num).round(),
        'soil_temp_0cm': (soilTemps0cm[index] as num).round(),
        'soil_temp_6cm': (soilTemps6cm[index] as num).round(),
        'rain': (rain[index] as num).round(),
      };
    });
  }

  String _formatTime(String isoTime) {
    final dt = DateTime.parse(isoTime).toLocal();
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatHour(String isoTime) {
    final dt = DateTime.parse(isoTime).toLocal();
    return '${dt.hour.toString().padLeft(2, '0')}:00';
  }

  String _weatherCodeToString(int code) {
    if (code == 0) return 'Clear sky';
    if (code == 1) return 'Mainly clear';
    if (code == 2) return 'Partly cloudy';
    if (code == 3) return 'Overcast';
    if (code >= 45 && code <= 48) return 'Fog';
    if (code >= 51 && code <= 55) return 'Drizzle';
    if (code >= 61 && code <= 65) return 'Rain';
    if (code >= 71 && code <= 77) return 'Snow';
    if (code >= 80 && code <= 82) return 'Rain showers';
    if (code >= 85 && code <= 86) return 'Snow showers';
    if (code >= 95 && code <= 99) return 'Thunderstorm';
    return 'Unknown';
  }
}
