import 'dart:math' as math;
import 'dart:typed_data';

/// Computes lowercase hexadecimal SHA-256 digest of [bytes] in pure Dart.
String sha256Hex(Uint8List bytes) {
  final Uint32List h = Uint32List.fromList(_initialHashConstants());
  final Uint32List k = _roundConstants();

  final int bitLen = bytes.length * 8;
  final int totalLen = ((bytes.length + 9 + 63) ~/ 64) * 64;
  final Uint8List padded = Uint8List(totalLen)
    ..setRange(0, bytes.length, bytes);
  padded[bytes.length] = 0x80;
  final ByteData lenView = ByteData.sublistView(padded, totalLen - 8, totalLen);
  lenView.setUint32(0, (bitLen ~/ 0x100000000) & 0xffffffff, Endian.big);
  lenView.setUint32(4, bitLen & 0xffffffff, Endian.big);

  final ByteData view = ByteData.sublistView(padded);
  final Uint32List w = Uint32List(64);

  for (int offset = 0; offset < totalLen; offset += 64) {
    for (int i = 0; i < 16; i++) {
      w[i] = view.getUint32(offset + i * 4, Endian.big);
    }
    for (int i = 16; i < 64; i++) {
      final int s0 =
          _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final int s1 =
          _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    int a = h[0], b = h[1], c = h[2], d = h[3];
    int e = h[4], f = h[5], g = h[6], hh = h[7];

    for (int i = 0; i < 64; i++) {
      final int s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final int ch = (e & f) ^ ((~e) & g);
      final int temp1 = (hh + s1 + ch + k[i] + w[i]) & 0xffffffff;
      final int s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final int maj = (a & b) ^ (a & c) ^ (b & c);
      final int temp2 = (s0 + maj) & 0xffffffff;

      hh = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }

    h[0] = (h[0] + a) & 0xffffffff;
    h[1] = (h[1] + b) & 0xffffffff;
    h[2] = (h[2] + c) & 0xffffffff;
    h[3] = (h[3] + d) & 0xffffffff;
    h[4] = (h[4] + e) & 0xffffffff;
    h[5] = (h[5] + f) & 0xffffffff;
    h[6] = (h[6] + g) & 0xffffffff;
    h[7] = (h[7] + hh) & 0xffffffff;
  }

  final StringBuffer sb = StringBuffer();
  for (final int word in h) {
    sb.write(word.toRadixString(16).padLeft(8, '0'));
  }
  return sb.toString();
}

int _rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & 0xffffffff;

List<int> _firstNPrimes(int count) {
  final List<int> primes = <int>[];
  int candidate = 2;
  while (primes.length < count) {
    bool isPrime = true;
    for (final int p in primes) {
      if (p * p > candidate) break;
      if (candidate % p == 0) {
        isPrime = false;
        break;
      }
    }
    if (isPrime) primes.add(candidate);
    candidate++;
  }
  return primes;
}

List<int> _initialHashConstants() {
  final List<int> primes = _firstNPrimes(8);
  return primes
      .map((int p) {
        final BigInt v = BigInt.from(p) << 64;
        BigInt x = BigInt.from((math.sqrt(p) * 4294967296.0).round());
        for (int i = 0; i < 6; i++) {
          x = (x + v ~/ x) >> 1;
        }
        while ((x + BigInt.one) * (x + BigInt.one) <= v) {
          x = x + BigInt.one;
        }
        while (x * x > v) {
          x = x - BigInt.one;
        }
        return (x & BigInt.from(0xffffffff)).toInt();
      })
      .toList(growable: false);
}

Uint32List _roundConstants() {
  final List<int> primes = _firstNPrimes(64);
  final Uint32List out = Uint32List(64);
  final BigInt mask = BigInt.from(0xffffffff);
  for (int i = 0; i < 64; i++) {
    final int p = primes[i];
    final BigInt v = BigInt.from(p) << 96;
    BigInt x = BigInt.from((math.pow(p, 1.0 / 3.0) * 4294967296.0).round());
    for (int step = 0; step < 6; step++) {
      x = (x * BigInt.two + v ~/ (x * x)) ~/ BigInt.from(3);
    }
    while ((x + BigInt.one) * (x + BigInt.one) * (x + BigInt.one) <= v) {
      x = x + BigInt.one;
    }
    while (x * x * x > v) {
      x = x - BigInt.one;
    }
    out[i] = (x & mask).toInt();
  }
  return out;
}
