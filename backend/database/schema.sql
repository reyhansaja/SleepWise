-- Skema database SleepWise (MySQL 8).
-- CREATE DATABASE sleepwise CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Akun aplikasi: login email + kata sandi, dua role (user|admin).
CREATE TABLE IF NOT EXISTS users (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(191) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('user', 'admin') NOT NULL DEFAULT 'user',
    username VARCHAR(50) NULL,
    birth_date DATE NULL,
    gender VARCHAR(20) NULL,
    occupation VARCHAR(100) NULL,
    avatar_id VARCHAR(50) NULL DEFAULT 'default-1',
    is_banned TINYINT(1) NOT NULL DEFAULT 0,
    banned_at TIMESTAMP NULL DEFAULT NULL,
    ban_reason VARCHAR(500) NULL DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_users_email (email)
);

CREATE TABLE IF NOT EXISTS predictions (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NULL,
    gender VARCHAR(20) NULL,
    age TINYINT UNSIGNED NULL,
    occupation VARCHAR(100) NULL,
    sleep_duration DECIMAL(5,2) NULL,
    physical_activity_level SMALLINT UNSIGNED NULL,
    stress_level TINYINT UNSIGNED NULL,
    bmi_category VARCHAR(30) NULL,
    heart_rate SMALLINT UNSIGNED NULL,
    daily_steps INT UNSIGNED NULL,
    systolic_bp SMALLINT UNSIGNED NULL,
    diastolic_bp SMALLINT UNSIGNED NULL,
    sleep_disorder VARCHAR(50) NULL,
    predicted_quality VARCHAR(20) NOT NULL,
    confidence DECIMAL(6,4) NULL,
    model_name VARCHAR(50) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_predictions_created_at (created_at),
    INDEX idx_predictions_user_id (user_id)
);

CREATE TABLE IF NOT EXISTS prediction_recommendations (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    prediction_id BIGINT UNSIGNED NOT NULL,
    category VARCHAR(50) NULL,
    message VARCHAR(500) NOT NULL,
    CONSTRAINT fk_recommendation_prediction
        FOREIGN KEY (prediction_id) REFERENCES predictions (id) ON DELETE CASCADE,
    INDEX idx_recommendation_prediction (prediction_id)
);

CREATE TABLE IF NOT EXISTS api_request_log (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    endpoint VARCHAR(100) NOT NULL,
    status_code SMALLINT NOT NULL,
    success TINYINT(1) NOT NULL,
    error_detail VARCHAR(500) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_api_log_created_at (created_at)
);

-- Riwayat training dari halaman web ML Training.
CREATE TABLE IF NOT EXISTS training_runs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    run_id VARCHAR(40) NOT NULL,
    dataset_filename VARCHAR(255) NULL,
    dataset_rows INT UNSIGNED NULL,
    target_column VARCHAR(100) NOT NULL,
    model_key VARCHAR(40) NOT NULL,
    model_name VARCHAR(60) NOT NULL,
    accuracy DECIMAL(8,6) NULL,
    f1_weighted DECIMAL(8,6) NULL,
    cv_f1_weighted DECIMAL(8,6) NULL,
    artifact_path VARCHAR(500) NULL,
    duration_ms INT UNSIGNED NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_training_runs_run_id (run_id),
    INDEX idx_training_runs_created_at (created_at)
);

-- Pengaturan notifikasi sirkadian & kebiasaan pengguna.
CREATE TABLE IF NOT EXISTS user_notification_settings (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NOT NULL,
    digital_sunset_enabled TINYINT(1) NOT NULL DEFAULT 1,
    bedtime_streak_enabled TINYINT(1) NOT NULL DEFAULT 1,
    circadian_milestone_enabled TINYINT(1) NOT NULL DEFAULT 1,
    push_notification_enabled TINYINT(1) NOT NULL DEFAULT 1,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_notif_settings (user_id),
    CONSTRAINT fk_notif_settings_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);

-- Daftar notifikasi (Digital Sunset, Streak, Milestone, Rekomendasi).
CREATE TABLE IF NOT EXISTS notifications (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NULL,
    title VARCHAR(150) NOT NULL,
    message VARCHAR(500) NOT NULL,
    category VARCHAR(50) NOT NULL,
    trigger_reason VARCHAR(255) NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_notifications_user_created (user_id, created_at),
    CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);


