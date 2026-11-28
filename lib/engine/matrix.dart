/// Matrix and vector operations (MATRIX / VECTOR modes). Up to 4x4 in the
/// grid editor, arbitrary dimensions in the engine.
library;

import 'dart:math' as math;

import 'package:data/matrix.dart' as dm;
import 'package:data/type.dart' show DataType;

import 'complex.dart';

class MatrixError implements Exception {
  final String message;
  MatrixError(this.message);
  @override
  String toString() => message;
}

class Matrix {
  final List<List<double>> a;
  Matrix(List<List<double>> rows) : a = rows.map((r) => [...r]).toList();
  factory Matrix.identity(int n) => Matrix([
        for (var i = 0; i < n; i++)
          [for (var j = 0; j < n; j++) i == j ? 1.0 : 0.0],
      ]);
  int get rows => a.length;
  int get cols => a.isEmpty ? 0 : a[0].length;
  double at(int i, int j) => a[i][j];

  dm.Matrix<double> _toDataMatrix() => dm.Matrix<double>.generate(
        DataType.float,
        rows,
        cols,
        (r, c) => a[r][c],
        format: dm.MatrixFormat.rowMajor,
      );

  static Matrix _fromDataMatrix(dm.Matrix<double> m) => Matrix([
        for (var i = 0; i < m.rowCount; i++)
          [for (var j = 0; j < m.colCount; j++) m.getUnchecked(i, j)],
      ]);

  Matrix operator +(Matrix o) {
    _same(o);
    return Matrix([
      for (var i = 0; i < rows; i++)
        [for (var j = 0; j < cols; j++) a[i][j] + o.a[i][j]],
    ]);
  }

  Matrix operator -(Matrix o) {
    _same(o);
    return Matrix([
      for (var i = 0; i < rows; i++)
        [for (var j = 0; j < cols; j++) a[i][j] - o.a[i][j]],
    ]);
  }

  Matrix operator *(Matrix o) {
    if (cols != o.rows) throw MatrixError('Dimension ERROR');
    return Matrix([
      for (var i = 0; i < rows; i++)
        [
          for (var j = 0; j < o.cols; j++)
            [for (var k = 0; k < cols; k++) a[i][k] * o.a[k][j]]
                .fold(0.0, (s, x) => s + x),
        ],
    ]);
  }

  Matrix scale(double k) =>
      Matrix([for (final r in a) r.map((x) => x * k).toList()]);

  Matrix get transpose => Matrix([
        for (var j = 0; j < cols; j++) [for (var i = 0; i < rows; i++) a[i][j]],
      ]);

  double get trace {
    if (rows != cols) throw MatrixError('Dimension ERROR');
    var s = 0.0;
    for (var i = 0; i < rows; i++) {
      s += a[i][i];
    }
    return s;
  }

  void _same(Matrix o) {
    if (rows != o.rows || cols != o.cols) throw MatrixError('Dimension ERROR');
  }

  double get determinant {
    if (rows != cols) throw MatrixError('Dimension ERROR');
    final m = [for (final r in a) [...r]];
    var det = 1.0;
    for (var c = 0; c < rows; c++) {
      var p = c;
      for (var r = c + 1; r < rows; r++) {
        if (m[r][c].abs() > m[p][c].abs()) p = r;
      }
      if (m[p][c].abs() < 1e-14) return 0;
      if (p != c) {
        final t = m[p];
        m[p] = m[c];
        m[c] = t;
        det = -det;
      }
      det *= m[c][c];
      for (var r = c + 1; r < rows; r++) {
        final f = m[r][c] / m[c][c];
        for (var k = c; k < rows; k++) {
          m[r][k] -= f * m[c][k];
        }
      }
    }
    return det;
  }

  Matrix get inverse {
    if (rows != cols) throw MatrixError('Dimension ERROR');
    final n = rows;
    final m = [
      for (var i = 0; i < n; i++)
        [...a[i], ...List.generate(n, (j) => i == j ? 1.0 : 0.0)],
    ];
    for (var c = 0; c < n; c++) {
      var p = c;
      for (var r = c + 1; r < n; r++) {
        if (m[r][c].abs() > m[p][c].abs()) p = r;
      }
      if (m[p][c].abs() < 1e-12) throw MatrixError('Math ERROR (singular)');
      final t = m[p];
      m[p] = m[c];
      m[c] = t;
      final d = m[c][c];
      for (var k = 0; k < 2 * n; k++) {
        m[c][k] /= d;
      }
      for (var r = 0; r < n; r++) {
        if (r == c) continue;
        final f = m[r][c];
        for (var k = 0; k < 2 * n; k++) {
          m[r][k] -= f * m[c][k];
        }
      }
    }
    return Matrix([for (final r in m) r.sublist(n)]);
  }

  Matrix pow(int k) {
    if (rows != cols) throw MatrixError('Dimension ERROR');
    var r = Matrix.identity(rows), b = this;
    var e = k;
    if (e < 0) {
      b = inverse;
      e = -e;
    }
    while (e > 0) {
      if (e & 1 == 1) r = r * b;
      b = b * b;
      e >>= 1;
    }
    return r;
  }

  /// Eigenvalues (real & complex) via `package:data` Hessenberg/Francis QR + symmetric QL.
  List<Complex> get eigenvalues {
    if (rows != cols || rows == 0) throw MatrixError('Dimension ERROR');
    final eig = _toDataMatrix().eigenvalue;
    final re = eig.realEigenvalues;
    final im = eig.imagEigenvalues;
    final list = [
      for (var i = 0; i < rows; i++)
        Complex(re[i].abs() < 1e-12 ? 0 : re[i], im[i].abs() < 1e-12 ? 0 : im[i]),
    ];
    list.sort((x, y) => x.re != y.re ? x.re.compareTo(y.re) : x.im.compareTo(y.im));
    return list;
  }

  /// Eigenvector columns via `package:data`.
  Matrix get eigenvectors {
    if (rows != cols || rows == 0) throw MatrixError('Dimension ERROR');
    return _fromDataMatrix(_toDataMatrix().eigenvalue.V);
  }

  /// LU decomposition (L, U, pivot vector) via `package:data`.
  ({Matrix l, Matrix u, List<int> pivot}) get lu {
    if (rows < cols || rows == 0) throw MatrixError('Dimension ERROR');
    final dec = _toDataMatrix().lu;
    return (
      l: _fromDataMatrix(dec.lower),
      u: _fromDataMatrix(dec.upper),
      pivot: dec.pivot,
    );
  }

  /// QR decomposition via `package:data`.
  ({Matrix q, Matrix r}) get qr {
    if (rows < cols || rows == 0) throw MatrixError('Dimension ERROR');
    final dec = _toDataMatrix().qr;
    return (q: _fromDataMatrix(dec.orthogonal), r: _fromDataMatrix(dec.upper));
  }

  /// Reduced row echelon form (Gauss-Jordan).
  Matrix get rref {
    final m = [for (final r in a) [...r]];
    var lead = 0;
    for (var r = 0; r < rows; r++) {
      if (lead >= cols) break;
      var i = r;
      while (m[i][lead].abs() < 1e-12) {
        i++;
        if (i == rows) {
          i = r;
          lead++;
          if (lead == cols) return _cleanMatrix(m);
        }
      }
      final tmp = m[i];
      m[i] = m[r];
      m[r] = tmp;
      final lv = m[r][lead];
      if (lv.abs() > 1e-12) {
        for (var j = 0; j < cols; j++) {
          m[r][j] /= lv;
        }
      }
      for (var k = 0; k < rows; k++) {
        if (k == r) continue;
        final f = m[k][lead];
        if (f.abs() > 1e-12) {
          for (var j = 0; j < cols; j++) {
            m[k][j] -= f * m[r][j];
          }
        }
      }
      lead++;
    }
    return _cleanMatrix(m);
  }

  static Matrix _cleanMatrix(List<List<double>> m) => Matrix([
        for (final r in m) [for (final x in r) x.abs() < 1e-11 ? 0.0 : x],
      ]);

  int get rank {
    final rr = rref;
    var count = 0;
    for (final row in rr.a) {
      if (row.any((x) => x.abs() > 1e-10)) count++;
    }
    return count;
  }

  @override
  String toString() => a.map((r) => r.map(_fmt).join('  ')).join('\n');
}

String _fmt(double d) {
  if (d.abs() < 1e-11) return '0';
  final s = double.parse(d.toStringAsPrecision(10));
  return s == s.roundToDouble() && s.abs() < 1e15 ? s.toInt().toString() : s.toString();
}

class Vec {
  final List<double> v;
  const Vec(this.v);
  Vec operator +(Vec o) {
    if (v.length != o.v.length) throw MatrixError('Dimension ERROR');
    return Vec([for (var i = 0; i < v.length; i++) v[i] + o.v[i]]);
  }

  Vec operator -(Vec o) {
    if (v.length != o.v.length) throw MatrixError('Dimension ERROR');
    return Vec([for (var i = 0; i < v.length; i++) v[i] - o.v[i]]);
  }

  Vec scale(double k) => Vec(v.map((x) => x * k).toList());
  double dot(Vec o) {
    if (v.length != o.v.length) throw MatrixError('Dimension ERROR');
    var s = 0.0;
    for (var i = 0; i < v.length; i++) {
      s += v[i] * o.v[i];
    }
    return s;
  }

  Vec cross(Vec o) {
    if (v.length != 3 || o.v.length != 3) throw MatrixError('Dimension ERROR');
    return Vec([
      v[1] * o.v[2] - v[2] * o.v[1],
      v[2] * o.v[0] - v[0] * o.v[2],
      v[0] * o.v[1] - v[1] * o.v[0],
    ]);
  }

  double get norm => math.sqrt(dot(this));

  /// Angle between vectors in radians.
  double angle(Vec o) {
    final d = norm * o.norm;
    if (d == 0) throw MatrixError('Math ERROR');
    return math.acos((dot(o) / d).clamp(-1.0, 1.0));
  }

  @override
  String toString() => '[${v.map(_fmt).join(', ')}]';
}
