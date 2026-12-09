/// Input prediksi dengan 7 fitur utama dataset SleepWise.
///
/// Nama field = nama kolom dataset, jadi payload API dibuat 1:1 tanpa
/// terjemahan tambahan dan tanpa field yang tidak dikenal model.
class PredictionInput {
  final String gender; // 'Male' | 'Female'
  final int age;
  final double sleepDuration; // jam
  final int stressLevel; // 1..10
  final String bmiCategory; // Underweight | Normal | Overweight | Obese
  final int heartRate; // bpm
  final int dailySteps;

  const PredictionInput({
    required this.gender,
    required this.age,
    required this.sleepDuration,
    required this.stressLevel,
    required this.bmiCategory,
    required this.heartRate,
    required this.dailySteps,
  });
}
