/// BASE-N mode: DEC/HEX/BIN/OCT conversion and bitwise logic (32-bit signed
/// two's complement like a real Casio).
library;

enum Radix { bin(2), oct(8), dec(10), hex(16);
  final int base;
  const Radix(this.base);
}

int _wrap32(int v) {
  v &= 0xFFFFFFFF;
  return v >= 0x80000000 ? v - 0x100000000 : v;
}

String toBase(int value, Radix r) {
  final v = _wrap32(value);
  if (r == Radix.dec) return v.toString();
  return (v & 0xFFFFFFFF).toRadixString(r.base).toUpperCase();
}

int fromBase(String s, Radix r) {
  if (r == Radix.dec) return int.parse(s);
  final v = int.parse(s, radix: r.base);
  return _wrap32(v);
}

int bAnd(int a, int b) => _wrap32(a & b);
int bOr(int a, int b) => _wrap32(a | b);
int bXor(int a, int b) => _wrap32(a ^ b);
int bXnor(int a, int b) => _wrap32(~(a ^ b));
int bNot(int a) => _wrap32(~a);
int bNeg(int a) => _wrap32(-a);

int bAdd(int a, int b) => _wrap32(a + b);
int bSub(int a, int b) => _wrap32(a - b);
int bMul(int a, int b) => _wrap32(a * b);
int bDiv(int a, int b) {
  if (b == 0) throw ArgumentError('Division by zero');
  return _wrap32(a ~/ b);
}

/// Group 32-bit binary output into nibbles for readability.
String formatBinGrouped(int value) {
  final raw = toBase(value, Radix.bin).padLeft(4, '0');
  final pad = (4 - raw.length % 4) % 4;
  final s = ('0' * pad) + raw;
  final groups = <String>[];
  for (var i = 0; i < s.length; i += 4) {
    groups.add(s.substring(i, i + 4));
  }
  return groups.join(' ');
}
