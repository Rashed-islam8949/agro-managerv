class SecurityConfig {
  final String? pin;
  final bool fingerprintEnabled;

  SecurityConfig({
    this.pin,
    this.fingerprintEnabled = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'pin': pin,
      'fingerprint_enabled': fingerprintEnabled ? 1 : 0,
    };
  }

  factory SecurityConfig.fromMap(Map<String, dynamic> map) {
    return SecurityConfig(
      pin: map['pin'],
      fingerprintEnabled: map['fingerprint_enabled'] == 1,
    );
  }
}
