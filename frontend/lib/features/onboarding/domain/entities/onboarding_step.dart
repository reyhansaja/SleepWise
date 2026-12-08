import 'package:flutter/material.dart';

class OnboardingStep {
  final String id;
  final int stepNumber;
  final String title;
  final String shortDescription;
  final String description;
  final String actionLabel;
  final IconData icon;
  final Color accentColor;
  final int? targetTabIndex;
  final String? targetRoute;

  const OnboardingStep({
    required this.id,
    required this.stepNumber,
    required this.title,
    required this.shortDescription,
    required this.description,
    required this.actionLabel,
    required this.icon,
    required this.accentColor,
    this.targetTabIndex,
    this.targetRoute,
  });
}

const List<OnboardingStep> kSleepWiseOnboardingSteps = [
  OnboardingStep(
    id: 'edit_profile',
    stepNumber: 1,
    title: 'Lengkapi Profil & Persona',
    shortDescription: 'Atur nama, data diri, dan avatar Anda.',
    description:
        'Atur nama, tanggal lahir, jenis kelamin, pekerjaan, dan pilih avatar sirkadian Anda.',
    actionLabel: 'Edit Profil',
    icon: Icons.person_outline_rounded,
    accentColor: Color(0xFF7C5CFC),
    targetRoute: '/edit-profile',
  ),
  OnboardingStep(
    id: 'first_predict',
    stepNumber: 2,
    title: 'Prediksi Kualitas Tidur Pertama',
    shortDescription: 'Isi parameter tidur untuk skor AI pertama.',
    description:
        'Isi parameter tidur & gaya hidup di tab Prediksi untuk mendapatkan skor & rekomendasi AI.',
    actionLabel: 'Mulai Prediksi',
    icon: Icons.nightlight_round,
    accentColor: Color(0xFF4ECDC4),
    targetTabIndex: 1,
  ),
  OnboardingStep(
    id: 'circadian_target',
    stepNumber: 3,
    title: 'Kenali Target Sirkadian & Tema',
    shortDescription: 'Cek target tidur dan coba tema gelap/terang.',
    description:
        'Tinjau target jam tidur, batas kafein, dan coba mode Gelap/Terang untuk kenyamanan mata.',
    actionLabel: 'Buka Profil',
    icon: Icons.track_changes_rounded,
    accentColor: Color(0xFFFF9F43),
    targetTabIndex: 4,
  ),
  OnboardingStep(
    id: 'history_stats',
    stepNumber: 4,
    title: 'Pantau Riwayat & Statistik',
    shortDescription: 'Lihat arsip prediksi dan grafik tren tidur.',
    description:
        'Lihat arsip hasil evaluasi Anda di Riwayat serta analisis tren mingguan di Statistik.',
    actionLabel: 'Lihat Riwayat',
    icon: Icons.insights_rounded,
    accentColor: Color(0xFF3FB950),
    targetTabIndex: 2,
  ),
];
