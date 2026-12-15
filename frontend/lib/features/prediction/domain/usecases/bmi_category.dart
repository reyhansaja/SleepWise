double calculateBmiValue({required double heightCm, required double weightKg}) {
  final heightMeters = heightCm / 100;
  return weightKg / (heightMeters * heightMeters);
}

String bmiCategoryForValue(double bmi) {
  if (bmi < 18.5) return 'Underweight';
  if (bmi < 25) return 'Normal';
  if (bmi < 30) return 'Overweight';
  return 'Obese';
}
