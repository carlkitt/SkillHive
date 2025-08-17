-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Aug 16, 2025 at 02:27 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `skillhivedb`
--

-- --------------------------------------------------------

--
-- Table structure for table `admin_logs`
--

CREATE TABLE `admin_logs` (
  `log_id` int(11) NOT NULL,
  `admin_id` int(11) DEFAULT NULL,
  `action` text DEFAULT NULL,
  `created_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `available_times`
--

CREATE TABLE `available_times` (
  `id` int(11) NOT NULL,
  `user_id` varchar(20) NOT NULL,
  `day` varchar(20) NOT NULL,
  `time` varchar(20) NOT NULL,
  `booked` int(11) DEFAULT 0,
  `capacity` int(11) NOT NULL,
  `ongoing` tinyint(1) DEFAULT 0,
  `created_at` datetime DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `bookings`
--

CREATE TABLE `bookings` (
  `id` int(11) NOT NULL,
  `available_time_id` int(11) NOT NULL,
  `user_id` varchar(20) NOT NULL,
  `status` enum('booked','cancelled') DEFAULT 'booked',
  `booked_at` datetime DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `categories`
--

CREATE TABLE `categories` (
  `id` int(10) UNSIGNED NOT NULL,
  `slug` varchar(128) NOT NULL,
  `name` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `image_url` varchar(2048) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `categories`
--

INSERT INTO `categories` (`id`, `slug`, `name`, `description`, `image_url`, `created_at`, `updated_at`) VALUES
(1, 'programming', 'Programming', 'Learn languages, algorithms and software development.', 'assets/images/mainpage_pictures/candc.png', '2025-08-16 04:00:00', '2025-08-16 11:12:01'),
(2, 'mathematics', 'Mathematics', 'Algebra, calculus, statistics and problem solving.', 'assets/images/mainpage_pictures/candd.png', '2025-08-16 04:00:00', '2025-08-16 11:12:01'),
(3, 'languages', 'Languages', 'Spoken and written language learning (English, Spanish, etc.).', 'assets/images/mainpage_pictures/pandg.png', '2025-08-16 04:00:00', '2025-08-16 11:12:01'),
(4, 'design', 'Design & UX', 'Graphic design, UX, UI and prototyping.', 'assets/images/mainpage_pictures/pandt.png', '2025-08-16 04:00:00', '2025-08-16 11:12:01'),
(5, 'business', 'Business & Entrepreneurship', 'Marketing, finance, startup and product management.', 'assets/images/mainpage_pictures/candc.png', '2025-08-16 04:00:00', '2025-08-16 11:12:01'),
(6, 'science', 'Science', 'Physics, chemistry, biology and scientific thinking.', 'assets/images/mainpage_pictures/candd.png', '2025-08-16 04:00:00', '2025-08-16 11:12:01'),
(7, 'music', 'Music', 'Instruments, theory and music production.', 'assets/images/mainpage_pictures/pandg.png', '2025-08-16 04:00:00', '2025-08-16 11:12:01');

-- --------------------------------------------------------

--
-- Table structure for table `featured_tutors`
--

CREATE TABLE `featured_tutors` (
  `id` int(10) UNSIGNED NOT NULL,
  `category_id` int(10) UNSIGNED NOT NULL,
  `tutor_id` int(10) UNSIGNED NOT NULL,
  `position` int(11) NOT NULL DEFAULT 0,
  `active` tinyint(1) NOT NULL DEFAULT 1,
  `starts_at` datetime DEFAULT NULL,
  `ends_at` datetime DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `featured_tutors`
--

INSERT INTO `featured_tutors` (`id`, `category_id`, `tutor_id`, `position`, `active`, `starts_at`, `ends_at`, `created_at`) VALUES
(1, 1, 1, 0, 1, NULL, NULL, '2025-08-16 11:17:23'),
(2, 1, 2, 1, 1, NULL, NULL, '2025-08-16 11:17:23'),
(3, 2, 3, 0, 1, NULL, NULL, '2025-08-16 11:17:23');

-- --------------------------------------------------------

--
-- Table structure for table `feedback`
--

CREATE TABLE `feedback` (
  `id` int(11) NOT NULL,
  `profile_url` varchar(255) DEFAULT NULL,
  `name` varchar(100) DEFAULT NULL,
  `helpful_count` int(11) DEFAULT 0,
  `rating` int(11) NOT NULL,
  `comment` text DEFAULT NULL,
  `date` datetime DEFAULT NULL,
  `is_helpful` tinyint(1) DEFAULT 0,
  `tutor_id` int(50) DEFAULT NULL,
  `session_id` int(50) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `files`
--

CREATE TABLE `files` (
  `file_id` int(11) NOT NULL,
  `session_id` int(11) DEFAULT NULL,
  `file_name` varchar(255) DEFAULT NULL,
  `firebase_url` text DEFAULT NULL,
  `uploaded_by` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `gamification`
--

CREATE TABLE `gamification` (
  `user_id` int(11) NOT NULL,
  `xp` int(11) DEFAULT NULL,
  `points` int(11) DEFAULT NULL,
  `level` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `gamification`
--

INSERT INTO `gamification` (`user_id`, `xp`, `points`, `level`) VALUES
(2, 99, 10000, 3),
(3, 100, 48990, 2),
(5, 4, 50000, 2),
(6, 88, 100, 5);

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `type` varchar(32) NOT NULL,
  `title` varchar(128) NOT NULL,
  `message` text NOT NULL,
  `icon` varchar(16) DEFAULT NULL,
  `is_read` tinyint(1) DEFAULT 0,
  `created_at` datetime DEFAULT current_timestamp(),
  `related_id` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `notifications`
--

INSERT INTO `notifications` (`id`, `user_id`, `type`, `title`, `message`, `icon`, `is_read`, `created_at`, `related_id`) VALUES
(1, 4, 'Payment', 'Payment', 'Jong Paid', NULL, 0, '2025-08-13 09:58:49', 123111);

-- --------------------------------------------------------

--
-- Table structure for table `official_students`
--

CREATE TABLE `official_students` (
  `id` int(11) NOT NULL,
  `student_id_no` varchar(50) NOT NULL,
  `full_name` varchar(100) DEFAULT NULL,
  `course` varchar(100) DEFAULT NULL,
  `year_level` int(11) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `official_students`
--

INSERT INTO `official_students` (`id`, `student_id_no`, `full_name`, `course`, `year_level`, `is_active`) VALUES
(9, '202300001', NULL, NULL, NULL, NULL);

-- --------------------------------------------------------

--
-- Table structure for table `ratings`
--

CREATE TABLE `ratings` (
  `rating_id` int(11) NOT NULL,
  `session_id` int(11) DEFAULT NULL,
  `tutor_id` int(11) NOT NULL,
  `rating` int(11) DEFAULT NULL,
  `COMMENT` text DEFAULT NULL,
  `created_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `ratings`
--

INSERT INTO `ratings` (`rating_id`, `session_id`, `tutor_id`, `rating`, `COMMENT`, `created_at`) VALUES
(9, NULL, 2, 5, 'Great tutor, very helpful!', NULL),
(10, NULL, 2, 4, 'Explained concepts clearly.', NULL),
(11, NULL, 3, 3, 'Session was okay, could be better.', NULL),
(12, NULL, 2, 5, 'Amazing experience!', NULL);

-- --------------------------------------------------------

--
-- Table structure for table `reject_comments`
--

CREATE TABLE `reject_comments` (
  `id` int(11) NOT NULL,
  `student_id_no` varchar(11) NOT NULL,
  `comment` mediumtext NOT NULL,
  `rejected_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `reject_comments`
--

INSERT INTO `reject_comments` (`id`, `student_id_no`, `comment`, `rejected_at`) VALUES
(4, '202300004', 'sefrsdfsd', '2025-08-11 23:40:55'),
(5, '202300003', 'admin ka boiii', '2025-08-13 09:35:35');

-- --------------------------------------------------------

--
-- Table structure for table `rewards`
--

CREATE TABLE `rewards` (
  `reward_id` int(11) NOT NULL,
  `name` varchar(100) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `cost` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `sessions`
--

CREATE TABLE `sessions` (
  `session_id` int(11) NOT NULL,
  `tutor_id` int(11) DEFAULT NULL,
  `category_id` int(10) UNSIGNED DEFAULT NULL,
  `learner_id` int(11) DEFAULT NULL,
  `skill_tag` varchar(100) DEFAULT NULL,
  `session_date` date DEFAULT NULL,
  `price` varchar(20) DEFAULT NULL,
  `title` varchar(255) DEFAULT NULL,
  `successful_sessions` int(11) DEFAULT 0,
  `rating` double DEFAULT 0,
  `rating_count` int(11) DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `sessions`
--

INSERT INTO `sessions` (`session_id`, `tutor_id`, `category_id`, `learner_id`, `skill_tag`, `session_date`, `price`, `title`, `successful_sessions`, `rating`, `rating_count`) VALUES
(6, 4, 1, 2, 'C++', '2025-08-15', '100', 'C++ Problem Solving', 12, 4.8, 25),
(7, 4, 1, 2, 'Java', '2025-08-16', '100', 'Java Fundamentals', 8, 4.5, 18),
(8, 4, 1, 5, 'SQL', '2025-08-17', '100', 'SQL and Database Development', 15, 4.7, 30),
(9, 5, 1, 6, 'PHP', '2025-08-18', '100', 'PHP Backend Development', 10, 2.5, 22),
(10, 5, 1, 2, 'Python', '2025-08-19', '120', 'Python for Data Science', 20, 4.9, 40);

-- --------------------------------------------------------

--
-- Table structure for table `session_attendance`
--

CREATE TABLE `session_attendance` (
  `attendance_id` int(11) NOT NULL,
  `session_id` int(11) DEFAULT NULL,
  `learner_id` int(11) DEFAULT NULL,
  `joined_at` datetime NOT NULL DEFAULT current_timestamp(),
  `attended` tinyint(1) NOT NULL DEFAULT 1,
  `left_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `shop_items`
--

CREATE TABLE `shop_items` (
  `item_id` int(11) NOT NULL,
  `name` varchar(100) DEFAULT NULL,
  `type` enum('voucher','border','badge','other') DEFAULT NULL,
  `description` text DEFAULT NULL,
  `image_url` varchar(255) DEFAULT NULL,
  `cost` int(11) DEFAULT NULL,
  `level_required` int(11) DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `shop_items`
--

INSERT INTO `shop_items` (`item_id`, `name`, `type`, `description`, `image_url`, `cost`, `level_required`) VALUES
(1, 'Beginner_border', 'border', 'Beginner border for leaners', 'assets/images/shop_items/profile_boarder.png', 0, 2),
(2, 'Blue Border', 'border', 'Stylish blue border for your profile.', 'assets/images/shop_items/profile_boarder.png', 100, 1),
(3, 'Golden Badge', 'badge', 'Shiny golden badge to show off achievements.', 'assets/images/shop_items/badge.png', 200, 2),
(4, 'Voucher: 10% Off', 'voucher', 'Get 10% off on selected services.', 'assets/images/shop_items/voucher.png', 150, 2),
(5, 'Red Border', 'border', 'Fiery red border for standout profiles.', 'assets/images/shop_items/profile_boarder.png', 120, 1),
(6, 'Silver Badge', 'badge', 'Elegant silver badge for mid-tier users.', 'assets/images/shop_items/badge.png', 180, 1),
(7, 'Voucher: Free Session', 'voucher', 'Redeem 1 free tutor session.', 'assets/images/vouchers/voucher.png', 300, 5),
(8, 'Green Border', 'border', 'Fresh green border to refresh your profile.', 'assets/images/shop_items/profile_boarder.png', 110, 5),
(9, 'Bronze Badge', 'badge', 'Starter badge for new users.', 'assets/images/shop_items/badge.png', 80, 5),
(10, 'Voucher: 1 Extra Spin', 'voucher', 'Grants one extra spin in games.', 'assets/images/vouchers/voucher.png', 90, 5),
(11, 'Black Border', 'border', 'Dark and cool black profile border.', 'assets/images/shop_items/profile_boarder.png', 140, 2),
(12, 'Platinum Badge', 'badge', 'Premium badge for elite members.', 'assets/images/shop_items/badge.png', 250, 6),
(13, 'Voucher: Skip Queue', 'voucher', 'Skip verification request queue.', 'assets/images/vouchers/voucher.png', 170, 1),
(14, 'Animated Flame Border', 'border', 'Animated flames around your profile.', 'assets/images/shop_items/profile_boarder.png', 300, 2),
(15, 'Badge of Honor', 'badge', 'Awarded to top-performing users.', 'assets/images/shop_items/badge.png', 220, 4),
(16, 'Voucher: Double Points', 'voucher', 'Earn double points in activities.', 'assets/images/vouchers/voucher.png', 190, 1),
(17, 'Rainbow Border', 'border', 'A colorful border for your flair.', 'assets/images/shop_items/profile_boarder.png', 200, 3),
(18, 'Mystery Badge', 'badge', '', 'assets/images/shop_items/badge.png', 210, 0),
(19, 'Voucher: Random Reward', 'voucher', 'Get a random in-app item.', 'assets/images/vouchers/voucher.png', 160, 0),
(20, 'Glitch Border', 'border', 'Glitch-style border effect.', 'assets/images/shop_items/profile_boarder.png', 130, 0),
(21, 'Voucher: Free Customization', 'voucher', 'Free avatar or theme customization.', 'assets/images/vouchers/voucher.png', 230, 0);

-- --------------------------------------------------------

--
-- Table structure for table `transactions`
--

CREATE TABLE `transactions` (
  `txn_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `session_id` int(11) DEFAULT NULL,
  `amount` decimal(10,2) DEFAULT NULL,
  `TYPE` enum('credit','debit') DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tutors`
--

CREATE TABLE `tutors` (
  `id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED DEFAULT NULL,
  `full_name` varchar(255) NOT NULL,
  `email` varchar(255) DEFAULT NULL,
  `role` varchar(32) NOT NULL DEFAULT 'tutor',
  `profile_pic_url` varchar(2048) DEFAULT NULL,
  `profile_pic_asset` varchar(255) DEFAULT NULL,
  `profile_border_url` varchar(2048) DEFAULT NULL,
  `badge_url` varchar(2048) DEFAULT NULL,
  `status` varchar(64) DEFAULT NULL,
  `rating` decimal(3,2) NOT NULL DEFAULT 0.00,
  `rating_count` int(11) NOT NULL DEFAULT 0,
  `successful_sessions` int(11) NOT NULL DEFAULT 0,
  `bio` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `tutors`
--

INSERT INTO `tutors` (`id`, `user_id`, `full_name`, `email`, `role`, `profile_pic_url`, `profile_pic_asset`, `profile_border_url`, `badge_url`, `status`, `rating`, `rating_count`, `successful_sessions`, `bio`, `created_at`, `updated_at`) VALUES
(1, 4, 'Admin User', 'admin@example.com', 'tutor', NULL, 'assets/images/profile_icons/5.jpg', 'assets/images/profile_icons/profile_boarder.png', 'assets/images/shop_items/badge.png\r\n', 'active', 4.80, 25, 12, 'Experienced tutor', '2025-07-03 01:15:00', '2025-08-16 11:29:03'),
(2, 5, 'Haha Hahaha', 'haha@example.com', 'tutor', NULL, 'assets/images/profile_icons/4.jpg', 'assets/images/profile_icons/profile_boarder.png', 'assets/images/shop_items/badge.png\r\n', 'active', 4.20, 10, 5, 'PHP & Web dev', '2025-07-04 00:45:00', '2025-08-16 11:29:03'),
(3, 6, 'Jorge Mirano', 'jorge@gmail.com', 'tutor', NULL, 'assets/images/profile_icons/6.jpg', 'assets/images/profile_icons/profile_boarder.png', 'assets/images/shop_items/badge.png\r\n', 'active', 4.60, 8, 7, 'Python & Data', '2025-06-11 02:22:00', '2025-08-16 11:29:03'),
(4, 7, 'Anna Cruz', 'anna.cruz@example.com', 'tutor', NULL, 'assets/images/mainpage_pictures/profile_pic.png', 'assets/images/profile_icons/profile_boarder.png', 'assets/images/shop_items/badge.png', 'active', 4.60, 59, 130, 'Career coach and communication expert', '2025-01-20 06:00:00', '2025-08-16 11:29:03'),
(5, 8, 'Carlos Reyes', 'c.reyes@example.com', 'tutor', 'uploads/profile_icons/creyes.jpg', NULL, 'assets/images/profile_icons/profile_boarder.png', 'assets/images/shop_items/badge.png\r\n', 'inactive', 3.90, 12, 30, 'Productivity tools trainer', '2025-03-12 01:00:00', '2025-08-16 11:29:03'),
(6, 9, 'Maria Santos', 'maria.santos@example.com', 'tutor', NULL, 'assets/images/mainpage_pictures/profile_pic.png', 'assets/images/profile_icons/profile_boarder.png', 'assets/images/shop_items/badge.png\r\n', 'active', 4.75, 98, 210, 'Creative & design instructor', '2025-02-28 03:00:00', '2025-08-16 11:29:03');

-- --------------------------------------------------------

--
-- Table structure for table `tutor_categories`
--

CREATE TABLE `tutor_categories` (
  `id` int(10) UNSIGNED NOT NULL,
  `tutor_id` int(10) UNSIGNED NOT NULL,
  `category_id` int(10) UNSIGNED NOT NULL,
  `is_primary` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tutor_profiles`
--

CREATE TABLE `tutor_profiles` (
  `tutor_id` int(11) NOT NULL,
  `bio` text DEFAULT NULL,
  `skills` text DEFAULT NULL,
  `availability` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`availability`)),
  `endorsement_pts` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `user_id` int(11) NOT NULL,
  `student_id_no` varchar(50) DEFAULT NULL,
  `username` varchar(20) NOT NULL,
  `email` varchar(100) DEFAULT NULL,
  `PASSWORD` varchar(255) DEFAULT NULL,
  `full_name` varchar(100) DEFAULT NULL,
  `role` enum('student','tutor','admin') DEFAULT NULL,
  `STATUS` enum('active','inactive') DEFAULT NULL,
  `is_verified` tinyint(1) DEFAULT 0,
  `apply_as_tutor` enum('n','p','y','r') NOT NULL DEFAULT 'n',
  `course` varchar(100) DEFAULT NULL,
  `year_level` int(11) DEFAULT NULL,
  `profile_pic_url` text DEFAULT NULL,
  `created_at` datetime DEFAULT NULL,
  `current_border` int(11) DEFAULT NULL,
  `current_badge` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`user_id`, `student_id_no`, `username`, `email`, `PASSWORD`, `full_name`, `role`, `STATUS`, `is_verified`, `apply_as_tutor`, `course`, `year_level`, `profile_pic_url`, `created_at`, `current_border`, `current_badge`) VALUES
(2, '202300001', 'carl', 'johndoe@example.com', '@a333333', 'John Doe', 'student', 'active', 1, 'n', 'BSIT', 3, 'assets/images/profile_icons/2.png', '2025-07-01 10:00:00', 2, 5),
(3, '202300002', 'baboy', 'janedoe@example.com', '@a123123', 'Jane Doe', 'student', 'active', 1, 'n', 'BSCS', 4, 'assets/images/profile_icons/3.jpg', '2025-07-02 11:30:00', 1, 3),
(4, '202300003', 'admin', 'admin@example.com', '@a121212', 'Admin User', 'tutor', 'active', 1, 'r', 'BSED', 0, 'assets/images/profile_icons/5.jpg', '2025-07-03 09:15:00', 0, 0),
(5, '202300004', 'haha', 'haha@example.com', '11111@a', 'haha hahahaha', 'tutor', 'inactive', 2, 'n', 'BSBA', 3, 'assets/images/profile_icons/4.jpg', '2025-07-04 08:45:00', 4, 7),
(6, '202300005', 'jorge', 'jorge@gmail.com', 'qweqwe1@', 'jorge mirano', 'student', 'active', 2, 'n', 'asddfasd', 3, 'assets/images/profile_icons/6.jpg', NULL, 1, 5);

-- --------------------------------------------------------

--
-- Table structure for table `user_inventory`
--

CREATE TABLE `user_inventory` (
  `inventory_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `item_id` int(11) DEFAULT NULL,
  `owned_at` datetime DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT NULL,
  `on_use` enum('0','1') NOT NULL DEFAULT '0',
  `category` enum('border','badge','voucher') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `user_inventory`
--

INSERT INTO `user_inventory` (`inventory_id`, `user_id`, `item_id`, `owned_at`, `is_active`, `on_use`, `category`) VALUES
(1, 2, 6, '2025-08-13 19:26:57', 1, '0', 'badge'),
(2, 2, 5, '2025-08-13 19:27:19', 1, '1', 'border'),
(3, 2, 19, '2025-08-13 19:49:45', 1, '0', 'voucher'),
(4, 2, 4, '2025-08-13 19:49:45', 1, '0', 'voucher'),
(6, 2, 21, '2025-08-13 20:34:15', 1, '0', 'voucher'),
(7, 2, 3, '2025-08-13 20:34:17', 1, '1', 'badge'),
(8, 2, 20, '2025-08-13 21:14:50', 1, '0', 'border'),
(9, 3, 2, '2025-08-13 21:24:50', 1, '1', 'border'),
(10, 3, 11, '2025-08-13 21:25:00', 1, '0', 'border'),
(11, 3, 3, '2025-08-13 21:25:01', 1, '1', 'badge'),
(12, 3, 18, '2025-08-13 21:25:05', 1, '0', 'badge'),
(13, 3, 18, '2025-08-13 21:25:06', 1, '0', 'badge'),
(14, 3, 4, '2025-08-13 21:25:09', 1, '0', 'voucher');

-- --------------------------------------------------------

--
-- Table structure for table `verification_requests`
--

CREATE TABLE `verification_requests` (
  `request_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `student_id_no` varchar(50) DEFAULT NULL,
  `id_photo_url` text DEFAULT NULL,
  `submitted_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `voucher_usage`
--

CREATE TABLE `voucher_usage` (
  `usage_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `item_id` int(11) DEFAULT NULL,
  `session_id` int(11) DEFAULT NULL,
  `applied_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `admin_logs`
--
ALTER TABLE `admin_logs`
  ADD PRIMARY KEY (`log_id`),
  ADD KEY `admin_id` (`admin_id`);

--
-- Indexes for table `available_times`
--
ALTER TABLE `available_times`
  ADD PRIMARY KEY (`id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `bookings`
--
ALTER TABLE `bookings`
  ADD PRIMARY KEY (`id`),
  ADD KEY `available_time_id` (`available_time_id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `categories`
--
ALTER TABLE `categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `slug` (`slug`);

--
-- Indexes for table `featured_tutors`
--
ALTER TABLE `featured_tutors`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_ft_tutor` (`tutor_id`),
  ADD KEY `category_id` (`category_id`,`position`);

--
-- Indexes for table `feedback`
--
ALTER TABLE `feedback`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `files`
--
ALTER TABLE `files`
  ADD PRIMARY KEY (`file_id`),
  ADD KEY `session_id` (`session_id`),
  ADD KEY `uploaded_by` (`uploaded_by`);

--
-- Indexes for table `gamification`
--
ALTER TABLE `gamification`
  ADD PRIMARY KEY (`user_id`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `official_students`
--
ALTER TABLE `official_students`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fkaa_student_id_no` (`student_id_no`);

--
-- Indexes for table `ratings`
--
ALTER TABLE `ratings`
  ADD PRIMARY KEY (`rating_id`),
  ADD UNIQUE KEY `session_id` (`session_id`),
  ADD KEY `fk_tutor` (`tutor_id`);

--
-- Indexes for table `reject_comments`
--
ALTER TABLE `reject_comments`
  ADD PRIMARY KEY (`id`),
  ADD KEY `student_id_no` (`student_id_no`);

--
-- Indexes for table `rewards`
--
ALTER TABLE `rewards`
  ADD PRIMARY KEY (`reward_id`);

--
-- Indexes for table `sessions`
--
ALTER TABLE `sessions`
  ADD PRIMARY KEY (`session_id`),
  ADD KEY `tutor_id` (`tutor_id`),
  ADD KEY `learner_id` (`learner_id`),
  ADD KEY `category_id` (`category_id`);

--
-- Indexes for table `session_attendance`
--
ALTER TABLE `session_attendance`
  ADD PRIMARY KEY (`attendance_id`),
  ADD UNIQUE KEY `ux_session_learner` (`session_id`,`learner_id`),
  ADD KEY `idx_session_id` (`session_id`),
  ADD KEY `idx_learner_id` (`learner_id`),
  ADD KEY `idxe_session_id` (`session_id`),
  ADD KEY `idxe_learner_id` (`learner_id`);

--
-- Indexes for table `shop_items`
--
ALTER TABLE `shop_items`
  ADD PRIMARY KEY (`item_id`);

--
-- Indexes for table `transactions`
--
ALTER TABLE `transactions`
  ADD PRIMARY KEY (`txn_id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `session_id` (`session_id`);

--
-- Indexes for table `tutors`
--
ALTER TABLE `tutors`
  ADD PRIMARY KEY (`id`),
  ADD KEY `full_name` (`full_name`),
  ADD KEY `role` (`role`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `tutor_categories`
--
ALTER TABLE `tutor_categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_tutor_category` (`tutor_id`,`category_id`),
  ADD KEY `category_id` (`category_id`);

--
-- Indexes for table `tutor_profiles`
--
ALTER TABLE `tutor_profiles`
  ADD PRIMARY KEY (`tutor_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`user_id`),
  ADD KEY `idx_student_id_no` (`student_id_no`),
  ADD KEY `idxes_student_id_no` (`student_id_no`),
  ADD KEY `idxess_student_id_no` (`student_id_no`);

--
-- Indexes for table `user_inventory`
--
ALTER TABLE `user_inventory`
  ADD PRIMARY KEY (`inventory_id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `item_id` (`item_id`);

--
-- Indexes for table `verification_requests`
--
ALTER TABLE `verification_requests`
  ADD PRIMARY KEY (`request_id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `voucher_usage`
--
ALTER TABLE `voucher_usage`
  ADD PRIMARY KEY (`usage_id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `item_id` (`item_id`),
  ADD KEY `session_id` (`session_id`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `admin_logs`
--
ALTER TABLE `admin_logs`
  MODIFY `log_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `available_times`
--
ALTER TABLE `available_times`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `bookings`
--
ALTER TABLE `bookings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `categories`
--
ALTER TABLE `categories`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT for table `featured_tutors`
--
ALTER TABLE `featured_tutors`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `feedback`
--
ALTER TABLE `feedback`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `files`
--
ALTER TABLE `files`
  MODIFY `file_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `official_students`
--
ALTER TABLE `official_students`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT for table `ratings`
--
ALTER TABLE `ratings`
  MODIFY `rating_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=13;

--
-- AUTO_INCREMENT for table `reject_comments`
--
ALTER TABLE `reject_comments`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `rewards`
--
ALTER TABLE `rewards`
  MODIFY `reward_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `sessions`
--
ALTER TABLE `sessions`
  MODIFY `session_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT for table `session_attendance`
--
ALTER TABLE `session_attendance`
  MODIFY `attendance_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `shop_items`
--
ALTER TABLE `shop_items`
  MODIFY `item_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=22;

--
-- AUTO_INCREMENT for table `transactions`
--
ALTER TABLE `transactions`
  MODIFY `txn_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tutors`
--
ALTER TABLE `tutors`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `tutor_categories`
--
ALTER TABLE `tutor_categories`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `user_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `user_inventory`
--
ALTER TABLE `user_inventory`
  MODIFY `inventory_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=15;

--
-- AUTO_INCREMENT for table `verification_requests`
--
ALTER TABLE `verification_requests`
  MODIFY `request_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `voucher_usage`
--
ALTER TABLE `voucher_usage`
  MODIFY `usage_id` int(11) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `admin_logs`
--
ALTER TABLE `admin_logs`
  ADD CONSTRAINT `admin_logs_ibfk_1` FOREIGN KEY (`admin_id`) REFERENCES `users` (`user_id`);

--
-- Constraints for table `available_times`
--
ALTER TABLE `available_times`
  ADD CONSTRAINT `available_times_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`student_id_no`);

--
-- Constraints for table `bookings`
--
ALTER TABLE `bookings`
  ADD CONSTRAINT `bookings_ibfk_1` FOREIGN KEY (`available_time_id`) REFERENCES `available_times` (`id`),
  ADD CONSTRAINT `bookings_ibfk_2` FOREIGN KEY (`user_id`) REFERENCES `users` (`student_id_no`);

--
-- Constraints for table `featured_tutors`
--
ALTER TABLE `featured_tutors`
  ADD CONSTRAINT `fk_ft_cat` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ft_tutor` FOREIGN KEY (`tutor_id`) REFERENCES `tutors` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `files`
--
ALTER TABLE `files`
  ADD CONSTRAINT `files_ibfk_1` FOREIGN KEY (`session_id`) REFERENCES `sessions` (`session_id`),
  ADD CONSTRAINT `files_ibfk_2` FOREIGN KEY (`uploaded_by`) REFERENCES `users` (`user_id`);

--
-- Constraints for table `gamification`
--
ALTER TABLE `gamification`
  ADD CONSTRAINT `gamification_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`);

--
-- Constraints for table `official_students`
--
ALTER TABLE `official_students`
  ADD CONSTRAINT `fk_student_id_no` FOREIGN KEY (`student_id_no`) REFERENCES `users` (`student_id_no`),
  ADD CONSTRAINT `fka_student_id_no` FOREIGN KEY (`student_id_no`) REFERENCES `users` (`student_id_no`),
  ADD CONSTRAINT `fkaa_student_id_no` FOREIGN KEY (`student_id_no`) REFERENCES `users` (`student_id_no`);

--
-- Constraints for table `ratings`
--
ALTER TABLE `ratings`
  ADD CONSTRAINT `fk_session` FOREIGN KEY (`session_id`) REFERENCES `sessions` (`session_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_sessions` FOREIGN KEY (`session_id`) REFERENCES `sessions` (`session_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_tutor` FOREIGN KEY (`tutor_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `ratings_ibfk_1` FOREIGN KEY (`session_id`) REFERENCES `sessions` (`session_id`);

--
-- Constraints for table `reject_comments`
--
ALTER TABLE `reject_comments`
  ADD CONSTRAINT `stud_id` FOREIGN KEY (`student_id_no`) REFERENCES `users` (`student_id_no`);

--
-- Constraints for table `sessions`
--
ALTER TABLE `sessions`
  ADD CONSTRAINT `sessions_ibfk_1` FOREIGN KEY (`tutor_id`) REFERENCES `users` (`user_id`),
  ADD CONSTRAINT `sessions_ibfk_2` FOREIGN KEY (`learner_id`) REFERENCES `users` (`user_id`);

--
-- Constraints for table `session_attendance`
--
ALTER TABLE `session_attendance`
  ADD CONSTRAINT `session_attendance_ibfk_1` FOREIGN KEY (`session_id`) REFERENCES `sessions` (`session_id`),
  ADD CONSTRAINT `session_attendance_ibfk_2` FOREIGN KEY (`learner_id`) REFERENCES `users` (`user_id`);

--
-- Constraints for table `transactions`
--
ALTER TABLE `transactions`
  ADD CONSTRAINT `transactions_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`),
  ADD CONSTRAINT `transactions_ibfk_2` FOREIGN KEY (`session_id`) REFERENCES `sessions` (`session_id`);

--
-- Constraints for table `tutor_categories`
--
ALTER TABLE `tutor_categories`
  ADD CONSTRAINT `fk_tc_cat` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_tc_tutor` FOREIGN KEY (`tutor_id`) REFERENCES `tutors` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `tutor_profiles`
--
ALTER TABLE `tutor_profiles`
  ADD CONSTRAINT `tutor_profiles_ibfk_1` FOREIGN KEY (`tutor_id`) REFERENCES `users` (`user_id`);

--
-- Constraints for table `user_inventory`
--
ALTER TABLE `user_inventory`
  ADD CONSTRAINT `user_inventory_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`),
  ADD CONSTRAINT `user_inventory_ibfk_2` FOREIGN KEY (`item_id`) REFERENCES `shop_items` (`item_id`);

--
-- Constraints for table `verification_requests`
--
ALTER TABLE `verification_requests`
  ADD CONSTRAINT `verification_requests_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`);

--
-- Constraints for table `voucher_usage`
--
ALTER TABLE `voucher_usage`
  ADD CONSTRAINT `voucher_usage_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`),
  ADD CONSTRAINT `voucher_usage_ibfk_2` FOREIGN KEY (`item_id`) REFERENCES `shop_items` (`item_id`),
  ADD CONSTRAINT `voucher_usage_ibfk_3` FOREIGN KEY (`session_id`) REFERENCES `sessions` (`session_id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
