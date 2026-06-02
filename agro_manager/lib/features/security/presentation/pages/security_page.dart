import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../providers/security_provider.dart';

class SecurityPage extends StatefulWidget {
  final Widget child;
  const SecurityPage({super.key, required this.child});

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final List<String> _enteredPin = [];
  String _errorText = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _triggerBiometricsOnLoad();
    });
  }

  void _triggerBiometricsOnLoad() async {
    final secProv = Provider.of<SecurityProvider>(context, listen: false);
    if (secProv.isPinSetup && secProv.config.fingerprintEnabled) {
      final success = await secProv.verifyBiometric();
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unlocked successfully via Biometrics!')),
        );
      }
    }
  }

  void _handleKeyPress(String key) {
    if (_enteredPin.length < 4) {
      setState(() {
        _enteredPin.add(key);
        _errorText = '';
      });

      if (_enteredPin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _handleBackspace() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin.removeLast();
        _errorText = '';
      });
    }
  }

  void _verifyPin() {
    final enteredPinStr = _enteredPin.join();
    final secProv = Provider.of<SecurityProvider>(context, listen: false);

    if (secProv.verifyPin(enteredPinStr)) {
      setState(() {
        _enteredPin.clear();
      });
    } else {
      setState(() {
        _enteredPin.clear();
        _errorText = 'Incorrect Security PIN. Try again.';
      });
    }
  }

  Widget _buildKeypadButton(String value) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => _handleKeyPress(value),
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 70,
        height: 70,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withOpacity(0.05),
          shape: BoxShape.circle,
        ),
        child: Text(
          value,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secProv = context.watch<SecurityProvider>();
    final theme = Theme.of(context);

    // If no pin is set, or app is unlocked, show the child app screens directly!
    if (!secProv.isPinSetup || !secProv.isAppLocked) {
      return widget.child;
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock, size: 64, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    'App Security Locked',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter your 4-digit security PIN to unlock the application',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 32),

                  // Pin Dots indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      final hasDigit = index < _enteredPin.length;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: hasDigit ? theme.colorScheme.primary : Colors.transparent,
                          border: Border.all(color: theme.colorScheme.primary, width: 2),
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 20),
                  if (_errorText.isNotEmpty)
                    Text(
                      _errorText,
                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),

                  const SizedBox(height: 40),

                  // Grid Keypad
                  Table(
                    children: [
                      TableRow(
                        children: [
                          _buildKeypadButton('1'),
                          _buildKeypadButton('2'),
                          _buildKeypadButton('3'),
                        ],
                      ),
                      const TableRow(children: [SizedBox(height: 16), SizedBox(height: 16), SizedBox(height: 16)]),
                      TableRow(
                        children: [
                          _buildKeypadButton('4'),
                          _buildKeypadButton('5'),
                          _buildKeypadButton('6'),
                        ],
                      ),
                      const TableRow(children: [SizedBox(height: 16), SizedBox(height: 16), SizedBox(height: 16)]),
                      TableRow(
                        children: [
                          _buildKeypadButton('7'),
                          _buildKeypadButton('8'),
                          _buildKeypadButton('9'),
                        ],
                      ),
                      const TableRow(children: [SizedBox(height: 16), SizedBox(height: 16), SizedBox(height: 16)]),
                      TableRow(
                        children: [
                          // Biometrics trigger or blank
                          secProv.config.fingerprintEnabled
                              ? IconButton(
                                  icon: Icon(Icons.fingerprint, size: 40, color: theme.colorScheme.secondary),
                                  onPressed: secProv.verifyBiometric,
                                )
                              : const SizedBox.shrink(),
                          _buildKeypadButton('0'),
                          IconButton(
                            icon: const Icon(Icons.backspace_outlined, size: 28),
                            onPressed: _handleBackspace,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
