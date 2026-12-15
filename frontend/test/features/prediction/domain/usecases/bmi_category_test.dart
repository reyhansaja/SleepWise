import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/prediction/domain/usecases/bmi_category.dart';

void main() {
  test('BMI dihitung dari tinggi dan berat', () {
    final bmi = calculateBmiValue(heightCm: 170, weightKg: 65);

    expect(bmi, closeTo(22.49, 0.01));
    expect(bmiCategoryForValue(bmi), 'Normal');
  });

  test('kategori mengikuti batas BMI dewasa WHO', () {
    expect(bmiCategoryForValue(18.49), 'Underweight');
    expect(bmiCategoryForValue(18.5), 'Normal');
    expect(bmiCategoryForValue(24.99), 'Normal');
    expect(bmiCategoryForValue(25), 'Overweight');
    expect(bmiCategoryForValue(29.99), 'Overweight');
    expect(bmiCategoryForValue(30), 'Obese');
  });
}
