<?php
// Simple DB test page for local verification. Remove after use.
header('Content-Type: text/html; charset=utf-8');
$dbHost = 'localhost';
$dbUser = 'root';
$dbPass = '';
$dbName = 'skillhivedb';

$mysqli = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
?>
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <title>DB Test - SkillHive</title>
  <style>body{font-family:Segoe UI,Arial,Helvetica,sans-serif;margin:20px} .ok{color:green} .err{color:red} pre{background:#f6f8fa;padding:10px;border-radius:6px}</style>
</head>
<body>
  <h1>SkillHive DB test</h1>
  <?php if ($mysqli->connect_error): ?>
    <div class="err"><strong>Connection failed:</strong> <?= htmlspecialchars($mysqli->connect_error) ?></div>
  <?php else: ?>
    <div class="ok"><strong>Connected to database:</strong> <?= htmlspecialchars($dbName) ?> at <?= htmlspecialchars($dbHost) ?></div>
    <hr />
    <h2>Quick checks</h2>
    <ul>
      <li>users count: <?php
        $r = $mysqli->query('SELECT COUNT(*) AS c FROM users');
        echo ($r ? (int)$r->fetch_assoc()['c'] : ('<span class="err">error: '.htmlspecialchars($mysqli->error).'</span>'));
      ?></li>
      <li>tutor_ratings count: <?php
        $r = $mysqli->query('SELECT COUNT(*) AS c FROM tutor_ratings');
        echo ($r ? (int)$r->fetch_assoc()['c'] : ('<span class="err">error: '.htmlspecialchars($mysqli->error).'</span>'));
      ?></li>
      <li>sessions (last 7 days): <?php
        $r = $mysqli->query("SELECT COUNT(*) AS c FROM sessions WHERE started_at >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)");
        echo ($r ? (int)$r->fetch_assoc()['c'] : ('<span class="err">error: '.htmlspecialchars($mysqli->error).'</span>'));
      ?></li>
      <li>payments sum (last 28 days): <?php
        $r = $mysqli->query("SELECT IFNULL(SUM(amount),0) AS s FROM payments WHERE started_at >= DATE_SUB(CURDATE(), INTERVAL 28 DAY)");
        echo ($r ? htmlspecialchars($r->fetch_assoc()['s']) : ('<span class="err">error: '.htmlspecialchars($mysqli->error).'</span>'));
      ?></li>
    </ul>

    <h3>Run exact analytics queries (debug)</h3>
    <pre>
-- Tutor ratings (top 5)
SELECT tutor_name, AVG(rating) AS avg_rating FROM tutor_ratings GROUP BY tutor_id ORDER BY avg_rating DESC LIMIT 5;

-- Sessions last 7 days grouped by weekday
SELECT DATE_FORMAT(started_at,'%a') AS day, COUNT(*) AS c FROM sessions WHERE started_at >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) GROUP BY DAYOFWEEK(started_at);

-- User growth last 6 months
SELECT DATE_FORMAT(created_at, '%b %Y') AS mon, COUNT(*) AS c FROM users WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH) GROUP BY mon ORDER BY MIN(created_at);

-- Payments last 28 days by week
SELECT WEEK(started_at) AS wk, SUM(amount) AS s FROM payments WHERE started_at >= DATE_SUB(CURDATE(), INTERVAL 28 DAY) GROUP BY wk ORDER BY wk;
    </pre>

    <?php $mysqli->close(); ?>
  <?php endif; ?>

  <p style="margin-top:18px; color:#666">When finished, delete this file for security.</p>
</body>
</html>
