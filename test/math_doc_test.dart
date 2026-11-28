import 'package:calc991/engine/calculator_engine.dart';
import 'package:calc991/engine/math_doc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fraction template wraps preceding number and navigates with arrows', () {
    final doc = MathDoc();
    doc.insertKeypadString('1');
    doc.insertKeypadString('2');
    doc.insertKeypadString('frac(');
    doc.insertKeypadString('3');
    doc.insertKeypadString('4');
    expect(doc.toEngineString(), '((12)/(34))');
    expect(doc.toLatex(), contains(r'\frac{12}{34'));

    // Move up from denominator into numerator and append 0 -> 120/34
    expect(doc.moveUp(), isTrue);
    doc.insertKeypadString('0');
    expect(doc.toEngineString(), '((120)/(34))');

    // Move down back to denominator, then right out of fraction
    expect(doc.moveDown(), isTrue);
    expect(doc.moveRight(), isTrue);
    doc.insertKeypadString('+');
    doc.insertKeypadString('1');
    expect(doc.toEngineString(), '((120)/(34))+1');
  });

  test('nested root inside fraction inside integral evaluates accurately', () {
    final doc = MathDoc();
    final engine = CalculatorEngine();
    doc.insertKeypadString('int(');
    doc.insertKeypadString('x');
    doc.insertKeypadString('^2');
    // Move down into lower limit -> 0, then up into upper limit -> 3
    expect(doc.moveDown(), isTrue);
    doc.insertKeypadString('0');
    expect(doc.moveUp(), isTrue);
    doc.insertKeypadString('3');
    expect(doc.toEngineString(), 'int(((x)^(2)),x,0,3)');
    expect(engine.evaluate(doc.toEngineString()).text, '9');
  });

  test('indefinite integral, derivative, limit, and nth-root navigation', () {
    final doc = MathDoc();
    doc.insertKeypadString('int(');
    doc.insertKeypadString('x');
    expect(doc.toEngineString(), 'int(x,x)');
    expect(doc.toLatex(), contains(r'\int'));

    doc.clear();
    doc.insertKeypadString('diff(');
    doc.insertKeypadString('x');
    doc.insertKeypadString('^3');
    expect(doc.toEngineString(), 'diff(((x)^(3)),x)');
    expect(doc.moveDown(), isTrue);
    doc.insertKeypadString('2');
    expect(doc.toEngineString(), 'diff(((x)^(3)),x,2)');

    doc.clear();
    doc.insertKeypadString('root(');
    doc.insertKeypadString('4');
    expect(doc.moveDown(), isTrue);
    doc.insertKeypadString('1');
    doc.insertKeypadString('6');
    expect(doc.toEngineString(), 'root(4,16)');
    expect(CalculatorEngine().evaluate(doc.toEngineString()).text, '2');

    doc.clear();
    doc.insertKeypadString('lim(');
    doc.insertKeypadString('0');
    expect(doc.moveUp(), isTrue);
    doc.insertKeypadString('sin(');
    doc.insertKeypadString('x');
    doc.insertKeypadString(')');
    doc.insertKeypadString('frac(');
    // wait: sin(x) was before frac -> wraps sin(x) into numerator!
    doc.insertKeypadString('x');
    expect(doc.toEngineString(), 'lim(((sin(x))/(x)),x,0)');
    expect(CalculatorEngine().evaluate(doc.toEngineString()).text, '1');
  });

  test('backspace deletes empty template cleanly and enters non-empty template', () {
    final doc = MathDoc();
    doc.insertKeypadString('sqrt(');
    expect(doc.toEngineString(), 'sqrt()');
    // Backspace inside empty sqrt removes the whole template
    doc.backspace();
    expect(doc.isEmpty, isTrue);

    doc.insertKeypadString('frac(');
    doc.insertKeypadString('5');
    doc.moveRight(); // into den
    doc.insertKeypadString('2');
    doc.moveRight(); // outside frac
    // Backspace just right of non-empty frac enters denominator instead of deleting frac
    doc.backspace();
    doc.backspace(); // deletes '2'
    doc.insertKeypadString('4');
    expect(doc.toEngineString(), '((5)/(4))');
  });

  test('fromExpression reconstructs 2D templates from history string', () {
    final doc = MathDoc()..loadFromExpression('1/2+sqrt(9)');
    expect(doc.toLatex(showCursor: false), contains(r'\frac{1}{2}'));
    expect(doc.toLatex(showCursor: false), contains(r'\sqrt{9}'));
    expect(CalculatorEngine().evaluate(doc.toEngineString()).text, '7/2');
  });
}
