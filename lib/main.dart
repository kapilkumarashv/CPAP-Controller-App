import 'package:animated_splash_screen/animated_splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CPAP App',
      debugShowCheckedModeBanner: false,
      home: AnimatedSplashScreen(
        splash: Container(
          color: const Color(0xFF004e9b),
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 200,
                  maxHeight: 400,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(
                      Icons.air,
                      size: 100,
                      color: Colors.white,
                    ),
                    SizedBox(height: 20),
                    Text(
                      "Mini CPAP",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        backgroundColor: const Color(0xFF004e9b),
        nextScreen: const CPAPControl(),
        duration: 3000,
        splashTransition: SplashTransition.fadeTransition,
      ),
    );
  }
}

class CPAPControl extends StatefulWidget {
  const CPAPControl({super.key});

  @override
  State<CPAPControl> createState() => _CPAPControlState();
}

class _CPAPControlState extends State<CPAPControl> with TickerProviderStateMixin {
  bool isOn = false;
  int selectedSpeed = 0;
  bool? isConnected; // null = checking, true = connected, false = disconnected
  final String espIp = 'http://192.168.196.210';
  late AnimationController _controller;
  late Animation<int> _animatedValue;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _animatedValue = AlwaysStoppedAnimation(selectedSpeed);
    checkConnection();
  }

  Future<void> checkConnection() async {
    setState(() => isConnected = null); // Show loading
    try {
      final response = await http.get(Uri.parse('$espIp/status'));
      if (response.statusCode == 200) {
        setState(() => isConnected = true);
      } else {
        setState(() => isConnected = false);
      }
    } catch (_) {
      setState(() => isConnected = false);
    }
  }

  Future<void> setThrottle(int percent) async {
    final url = Uri.parse('$espIp/throttle?val=$percent');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        HapticFeedback.mediumImpact();
        _controller.reset();
        _animatedValue = IntTween(begin: selectedSpeed, end: percent).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
        )..addListener(() {
            setState(() {});
          });
        _controller.forward();
        setState(() {
          selectedSpeed = percent;
          isConnected = true;
        });
      } else {
        throw Exception("ESP not reachable");
      }
    } catch (e) {
      setState(() => isConnected = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Unable to reach ESP device")),
      );
    }
  }

  Future<bool> showPowerOffConfirmation() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Confirm"),
            content: const Text("Are you sure you want to turn off the CPAP?"),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
              ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text("Turn Off")),
            ],
          ),
        ) ??
        false;
  }

  Widget buildHeader() {
    return Container(
      height: 100,
      child: Column(
        children: [
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: const Color.fromARGB(255, 245, 201, 2),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30.0)),
              border: Border.all(color: const Color.fromARGB(255, 245, 201, 2), width: 4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.7),
                  spreadRadius: 4,
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Padding(
              padding: EdgeInsets.only(top: 21.0),
              child: Text(
                "Mini CPAP Controller",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF004e9b),
                  fontSize: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildStatusIndicator() {
    if (isConnected == null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 8),
          Text("Checking connection...", style: TextStyle(color: Colors.orange)),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.circle,
          color: isConnected! ? Colors.green : Colors.red,
          size: 12,
        ),
        const SizedBox(width: 5),
        Text(
          isConnected! ? "Connected" : "Disconnected",
          style: TextStyle(color: isConnected! ? Colors.green : Colors.red, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget buildSpeedButtons() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [25, 50, 75, 100].map((value) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          child: ElevatedButton(
            onPressed: () => setThrottle(value),
            style: ElevatedButton.styleFrom(
              backgroundColor: selectedSpeed == value ? Colors.green : const Color(0xFF004e9b),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 28),
              elevation: 8,
              shadowColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: Text("$value%", style: const TextStyle(fontSize: 20, color: Colors.white)),
          ),
        );
      }).toList(),
    );
  }

  Widget buildThrottleDisplay() {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: isOn ? 1 : 0,
      child: isOn
          ? Container(
              width: 280,
              height: 280,
              margin: const EdgeInsets.only(top: 30),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.85),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.6),
                    blurRadius: 20,
                    spreadRadius: 4,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "THROTTLE",
                    style: TextStyle(color: Colors.white70, fontSize: 20, letterSpacing: 1),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "${_animatedValue.value}%",
                    style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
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
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage("assets/findpage.jpg"),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        buildHeader(),
                        const SizedBox(height: 10),
                        buildStatusIndicator(),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          icon: Icon(
                            isOn ? Icons.power_settings_new : Icons.play_arrow,
                            size: 30,
                          ),
                          label: Text(
                            isOn ? "CPAP OFF" : "CPAP ON",
                            style: const TextStyle(fontSize: 20),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isOn ? Colors.red : Colors.green,
                            minimumSize: const Size(double.infinity, 60),
                            elevation: 10,
                            shadowColor: Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          ),
                          onPressed: (isConnected == null)
                              ? null
                              : () async {
                                  if (isOn) {
                                    final confirm = await showPowerOffConfirmation();
                                    if (!confirm) return;
                                    try {
                                      await setThrottle(0);
                                    } catch (_) {}
                                    setState(() {
                                      isOn = false;
                                      selectedSpeed = 0;
                                    });
                                  } else {
                                    if (isConnected == false) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text("Cannot turn on. Device is disconnected.")),
                                      );
                                      return;
                                    }
                                    setState(() {
                                      isOn = true;
                                    });
                                    await setThrottle(25); // Default throttle on power ON
                                  }
                                },
                        ),
                        const SizedBox(height: 20),
                        if (isOn) buildSpeedButtons(),
                        buildThrottleDisplay(),
                        const Spacer(),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
