import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:math';

void main() {
  runApp(const SensorApp());
}

class SensorApp extends StatelessWidget {
  const SensorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Motion & Sensor Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const SensorDashboard(),
    );
  }
}

class SensorDashboard extends StatefulWidget {
  const SensorDashboard({super.key});

  @override
  State<SensorDashboard> createState() => _SensorDashboardState();
}

class _SensorDashboardState extends State<SensorDashboard>
    with SingleTickerProviderStateMixin {
  // ========================================
  // SENSOR 1: ACCELEROMETER DATA
  // ========================================
  double accelX = 0.0;
  double accelY = 0.0;
  double accelZ = 0.0;
  bool shakeDetected = false; // Flag untuk mencegah multiple pop-up
  int shakeCount = 0; // Counter untuk tracking shake events

  // ========================================
  // SENSOR 2: GYROSCOPE DATA
  // ========================================
  double gyroX = 0.0;
  double gyroY = 0.0;
  double gyroZ = 0.0;

  // ========================================
  // SENSOR 3: MAGNETOMETER DATA
  // ========================================
  double magnetX = 0.0;
  double magnetY = 0.0;
  double magnetZ = 0.0;
  double compassDegree = 0.0;

  // ========================================
  // ANIMATION & UI STATE
  // ========================================
  late AnimationController _compassAnimController;

  @override
  void initState() {
    super.initState();
    _compassAnimController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _initSensors();
  }

  @override
  void dispose() {
    _compassAnimController.dispose();
    super.dispose();
  }

  // ========================================
  // INISIALISASI SENSOR LISTENERS
  // ========================================
  void _initSensors() {
    // ========================================
    // SENSOR 1: ACCELEROMETER LISTENER
    // ========================================
    // Mendengarkan perubahan akselerasi pada semua sumbu (X, Y, Z)
    accelerometerEvents.listen((AccelerometerEvent event) {
      setState(() {
        accelX = event.x;
        accelY = event.y;
        accelZ = event.z;

        // HITUNG MAGNITUDE (kecepatan total gerakan)
        // Formula: sqrt(x² + y² + z²)
        double magnitude =
            sqrt(accelX * accelX + accelY * accelY + accelZ * accelZ);

        // DETEKSI SHAKE - jika magnitude > 25 dan belum ada shake sebelumnya
        if (magnitude > 25 && !shakeDetected) {
          shakeDetected = true;
          shakeCount++; // Increment shake counter
          _showShakePopup(); // Tampilkan AlertDialog

          // Reset flag setelah 500ms untuk mencegah multiple pop-up dari shake yang sama
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              setState(() {
                shakeDetected = false;
              });
            }
          });
        }
      });
    });

    // ========================================
    // SENSOR 2: GYROSCOPE LISTENER
    // ========================================
    // Mendengarkan perubahan rotasi/putaran pada sumbu X, Y, Z
    gyroscopeEvents.listen((GyroscopeEvent event) {
      setState(() {
        gyroX = event.x;
        gyroY = event.y;
        gyroZ = event.z;
      });
    });

    // ========================================
    // SENSOR 3: MAGNETOMETER LISTENER
    // ========================================
    // Mendengarkan medan magnet untuk menentukan arah kompas
    magnetometerEvents.listen((MagnetometerEvent event) {
      setState(() {
        magnetX = event.x;
        magnetY = event.y;
        magnetZ = event.z;

        // Hitung derajat kompas
        compassDegree = _getCompassDegree();
      });
    });
  }

  // ========================================
  // FUNGSI: TAMPILKAN POP-UP SHAKE DETECTION
  // ========================================
  void _showShakePopup() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            '🚨 PERINGATAN!',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.vibration, size: 48, color: Colors.red),
              SizedBox(height: 16),
              Text(
                '🚨 PERANGKAT TELAH DI-SHAKE!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Perangkat Anda mendeteksi gerakan cepat.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: const Text('OK', style: TextStyle(fontSize: 14)),
              ),
            ),
          ],
        );
      },
    );
  }

  // ========================================
  // FUNGSI: HITUNG DERAJAT KOMPAS
  // ========================================
  // Menggunakan atan2 untuk menghitung sudut dari nilai X dan Y magnetometer
  double _getCompassDegree() {
    // Formula: atan2(Y, X) menghasilkan radian
    double angle = atan2(magnetY, magnetX) * 180 / pi;

    // Konversi negatif menjadi positif (range 0-360)
    if (angle < 0) {
      angle += 360;
    }

    return angle;
  }

  // ========================================
  // FUNGSI: DAPATKAN ARAH KARDINAL KOMPAS
  // ========================================
  // Mengkonversi derajat menjadi arah utama (UTARA, TIMUR, dst)
  String _getCompassDirection(double degree) {
    if (degree >= 337.5 || degree < 22.5) return 'UTARA';
    if (degree >= 22.5 && degree < 67.5) return 'TIMUR LAUT';
    if (degree >= 67.5 && degree < 112.5) return 'TIMUR';
    if (degree >= 112.5 && degree < 157.5) return 'TENGGARA';
    if (degree >= 157.5 && degree < 202.5) return 'SELATAN';
    if (degree >= 202.5 && degree < 247.5) return 'BARAT DAYA';
    if (degree >= 247.5 && degree < 292.5) return 'BARAT';
    return 'BARAT LAUT'; // 292.5 - 337.5
  }

  // ========================================
  // FUNGSI: DAPATKAN WARNA GYROSCOPE
  // ========================================
  // Menentukan warna berdasarkan ada/tidaknya rotasi aktif
  Color _getGyroColor() {
    // Jika ada rotasi aktif (nilai > 0.1), warna MERAH
    // Jika stabil (nilai ≈ 0), warna HIJAU
    bool isRotating =
        gyroX.abs() > 0.1 || gyroY.abs() > 0.1 || gyroZ.abs() > 0.1;
    return isRotating ? Colors.red : Colors.green;
  }

  // ========================================
  // FUNGSI: CEK STATUS ROTASI GYROSCOPE
  // ========================================
  String _getGyroStatus() {
    bool isRotating =
        gyroX.abs() > 0.1 || gyroY.abs() > 0.1 || gyroZ.abs() > 0.1;
    return isRotating ? '⚠️ ROTASI AKTIF' : '✅ STABIL';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text(
          '📱 Motion & Sensor Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.deepPurple.withOpacity(0.1),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===== INFO BOX =====
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Shake Count: $shakeCount | Coba gerakkan device Anda!',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ===== SENSOR 1: ACCELEROMETER CARD =====
            _buildAccelerometerCard(),
            const SizedBox(height: 16),

            // ===== SENSOR 2: GYROSCOPE CARD =====
            _buildGyroscopeCard(),
            const SizedBox(height: 16),

            // ===== SENSOR 3: MAGNETOMETER CARD =====
            _buildMagnetometerCard(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ========================================
  // UI: BUILD ACCELEROMETER CARD
  // ========================================
  Widget _buildAccelerometerCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              Colors.blue.withOpacity(0.1),
              Colors.blue.withOpacity(0.05),
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.speed, color: Colors.blue, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'ACCELEROMETER',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Percepatan',
                    style: TextStyle(fontSize: 10, color: Colors.blue),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Deteksi gerakan cepat perangkat (Shake Detection)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // Axis Values
            _buildAxisValue('X', accelX, Colors.blue),
            _buildAxisValue('Y', accelY, Colors.blue),
            _buildAxisValue('Z', accelZ, Colors.blue),

            const SizedBox(height: 12),

            // Magnitude & Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Magnitude: ${sqrt(accelX * accelX + accelY * accelY + accelZ * accelZ).toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    sqrt(accelX * accelX + accelY * accelY + accelZ * accelZ) >
                            25
                        ? '🚨 SHAKE!'
                        : '✅ Aman',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: sqrt(accelX * accelX + accelY * accelY +
                                  accelZ * accelZ) >
                              25
                          ? Colors.red
                          : Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ========================================
  // UI: BUILD GYROSCOPE CARD
  // ========================================
  Widget _buildGyroscopeCard() {
    Color gyroColor = _getGyroColor();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              Colors.green.withOpacity(0.1),
              Colors.green.withOpacity(0.05),
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.rotate_right, color: Colors.green, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'GYROSCOPE',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Rotasi',
                    style: TextStyle(fontSize: 10, color: Colors.green),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Deteksi putaran/rotasi perangkat dalam satuan rad/s',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // Gyro Values dengan Format Besar & Unit rad/s
            _buildGyroValue('X', gyroX, gyroColor),
            _buildGyroValue('Y', gyroY, gyroColor),
            _buildGyroValue('Z', gyroZ, gyroColor),

            const SizedBox(height: 12),

            // Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: gyroColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: gyroColor, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _getGyroStatus(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: gyroColor,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ========================================
  // UI: BUILD MAGNETOMETER CARD (KOMPAS)
  // ========================================
  Widget _buildMagnetometerCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              Colors.orange.withOpacity(0.1),
              Colors.orange.withOpacity(0.05),
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.explore, color: Colors.orange, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'MAGNETOMETER',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Deteksi arah medan magnet (Kompas)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 24),

            // KOMPAS VISUAL - Animated & Smooth
            _buildCompassVisual(),

            const SizedBox(height: 20),

            // Derajat Display
            Text(
              '${compassDegree.toStringAsFixed(1)}°',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),

            const SizedBox(height: 8),

            // Arah Kardinal
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getCompassDirection(compassDegree),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Raw Data Display
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    'X: ${magnetX.toStringAsFixed(2)} | Y: ${magnetY.toStringAsFixed(2)} | Z: ${magnetZ.toStringAsFixed(2)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ========================================
  // HELPER: Build Axis Value (Accelerometer)
  // ========================================
  Widget _buildAxisValue(String axis, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$axis Axis:',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              value.toStringAsFixed(2),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ========================================
  // HELPER: Build Gyro Value (Format Besar + Unit)
  // ========================================
  Widget _buildGyroValue(String axis, double value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$axis Axis:',
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value.toStringAsFixed(3),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'rad/s',
                  style: TextStyle(
                    fontSize: 9,
                    color: color.withOpacity(0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========================================
  // HELPER: Build Kompas Visual (Animated & Smooth)
  // ========================================
  Widget _buildCompassVisual() {
    // Kompas berputar smooth sesuai derajat yang dihitung
    return Transform.rotate(
      angle: -compassDegree * pi / 180, // Negatif agar berputar dengan benar
      child: Container(
        width: 220,
        height: 220,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.orange, width: 3),
          color: Colors.orange.withOpacity(0.05),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withOpacity(0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Background grid (optional aesthetic)
            CustomPaint(
              size: const Size(220, 220),
              painter: CompassGridPainter(),
            ),

            // Direction Labels
            Positioned(
              top: 16,
              child: Transform.rotate(
                angle: compassDegree * pi / 180, // Rotate balik untuk counter effect
                child: const Text(
                  '↑ U',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 16,
              child: Transform.rotate(
                angle: compassDegree * pi / 180,
                child: const Text(
                  'S ↓',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 16,
              child: Transform.rotate(
                angle: compassDegree * pi / 180,
                child: const Text(
                  '→ T',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              child: Transform.rotate(
                angle: compassDegree * pi / 180,
                child: const Text(
                  '← B',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
            ),

            // Needle (Jarum Kompas) - Red Triangle
            Container(
              width: 6,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(3),
              ),
            ),

            // Center Circle
            Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.orange,
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange,
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ========================================
// CUSTOM PAINTER: Compass Grid Background
// ========================================
class CompassGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.orange.withOpacity(0.1)
      ..strokeWidth = 0.5;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw cardinal direction lines
    const double cardinalRadius = 95;
    const double intercardinalRadius = 85;

    // Cardinal directions (N, S, E, W)
    final List<Offset> cardinals = [
      Offset(center.dx, center.dy - cardinalRadius), // N
      Offset(center.dx, center.dy + cardinalRadius), // S
      Offset(center.dx + cardinalRadius, center.dy), // E
      Offset(center.dx - cardinalRadius, center.dy), // W
    ];

    // Draw cardinal lines
    for (var cardinal in cardinals) {
      canvas.drawLine(center, cardinal, paint);
    }

    // Intercardinal directions (NE, SE, SW, NW)
    final double angle45 = 45 * pi / 180;
    final List<Offset> intercardinals = [
      Offset(
        center.dx + intercardinalRadius * cos(angle45),
        center.dy - intercardinalRadius * sin(angle45),
      ), // NE
      Offset(
        center.dx + intercardinalRadius * cos(angle45),
        center.dy + intercardinalRadius * sin(angle45),
      ), // SE
      Offset(
        center.dx - intercardinalRadius * cos(angle45),
        center.dy + intercardinalRadius * sin(angle45),
      ), // SW
      Offset(
        center.dx - intercardinalRadius * cos(angle45),
        center.dy - intercardinalRadius * sin(angle45),
      ), // NW
    ];

    // Draw intercardinal lines
    paint.strokeWidth = 0.3;
    paint.color = Colors.orange.withOpacity(0.05);
    for (var intercardinal in intercardinals) {
      canvas.drawLine(center, intercardinal, paint);
    }
  }

  @override
  bool shouldRepaint(CompassGridPainter oldDelegate) => false;
}
