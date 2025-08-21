<?php
// Admin UI: bulk import enrolled_students from CSV
// Requires admin session (falls back to Basic Auth like other admin pages)

session_start();

// CSRF token for forms
if (empty($_SESSION['csrf_token'])) {
  try { $_SESSION['csrf_token'] = bin2hex(random_bytes(16)); } catch (Exception $e) { $_SESSION['csrf_token'] = bin2hex(mt_rand()); }
}
$csrf = $_SESSION['csrf_token'];

$dbHost = '127.0.0.1';
$dbUser = 'root';
$dbPass = '';
$dbName = 'skillhivedb';

$mysqli = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($mysqli->connect_errno) {
    die('DB connection failed: ' . $mysqli->connect_error);
}

// Require admin session; fall back to Basic Auth
if (empty($_SESSION['admin_logged_in'])) {
    if (!isset($_SERVER['PHP_AUTH_USER'])) {
        header('WWW-Authenticate: Basic realm="Admin area"');
        header('HTTP/1.0 401 Unauthorized');
        echo 'Authentication required.';
        exit;
    } else {
        // check credentials against users table
        $authUser = $mysqli->real_escape_string($_SERVER['PHP_AUTH_USER']);
        $authPass = $mysqli->real_escape_string($_SERVER['PHP_AUTH_PW'] ?? '');
        $q = $mysqli->query("SELECT user_id FROM users WHERE role='admin' AND email='".$authUser."' AND PASSWORD='".$authPass."' LIMIT 1");
        if ($q && $q->num_rows === 1) {
            $r = $q->fetch_assoc();
            $_SESSION['admin_logged_in'] = true;
            $_SESSION['admin_id'] = $r['user_id'];
        } else {
            header('HTTP/1.0 403 Forbidden');
            echo 'Forbidden';
            exit;
        }
    }
}

// Download CSV template
if (isset($_GET['template'])) {
    header('Content-Type: text/csv');
    header('Content-Disposition: attachment; filename="enrolled_students_template.csv"');
  $out = fopen('php://output', 'w');
  // include college column in template
  fputcsv($out, ['student_id', 'full_name', 'course', 'college', 'year_level', 'section', 'is_active']);
  // sample rows (student_id, full_name, course, college, year_level, section, is_active)
  fputcsv($out, ['202400100', 'Juan Dela Cruz', 'BSIT', 'CCS', '3', 'A', '1']);
  fputcsv($out, ['202400101', 'Maria Clara', 'BSCS', 'CCS', '2', 'B', '1']);
    fclose($out);
    exit;
}

$report = null;
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_FILES['csvfile'])) {
  // CSRF check
  if (empty($_POST['csrf_token']) || $_POST['csrf_token'] !== $_SESSION['csrf_token']) {
    http_response_code(400);
     $posted = isset($_POST['csrf_token']) ? $_POST['csrf_token'] : '(none)';
    $expected = isset($_SESSION['csrf_token']) ? $_SESSION['csrf_token'] : '(none)';
    $sid = session_id();
    $cookie = isset($_COOKIE[session_name()]) ? $_COOKIE[session_name()] : '(no session cookie)';
    $isLocal = (isset($_SERVER['REMOTE_ADDR']) && in_array($_SERVER['REMOTE_ADDR'], ['127.0.0.1','::1'])) || (isset($_SERVER['HTTP_HOST']) && strpos($_SERVER['HTTP_HOST'], 'localhost') !== false);
    if ($isLocal) {
      echo "Invalid CSRF token\nPosted: {$posted}\nExpected: {$expected}\nSession ID: {$sid}\nSession cookie: {$cookie}";
    } else {
      echo 'Invalid CSRF token';
    }
    exit;
  }
    $file = $_FILES['csvfile'];
    if ($file['error'] !== UPLOAD_ERR_OK) {
        $report = ['error' => 'File upload error code: ' . $file['error']];
    } else {
        $tmp = $file['tmp_name'];
        $handle = fopen($tmp, 'r');
        if (!$handle) {
            $report = ['error' => 'Unable to open uploaded file.'];
        } else {
            // read first row to check headers
            $first = fgetcsv($handle);
            if ($first === false) {
                $report = ['error' => 'CSV is empty'];
            } else {
                // Normalize header names if present (now includes college)
                $hasHeader = false;
                $headers = array_map('trim', $first);
                $lower = array_map('strtolower', $headers);
                $expected = ['student_id','full_name','course','college','year_level','section','is_active'];
                if (count(array_intersect($expected, $lower)) >= 2) {
                    $hasHeader = true;
                    $map = array_flip($lower);
                } else {
                    // no header, reset file pointer to start
                    rewind($handle);
                }

                $maxRows = 5000;
                $processed = 0; $inserted = 0; $updated = 0; $skipped = 0; $errors = [];

                // Prepare statements (include college column)
                $sel = $mysqli->prepare('SELECT id FROM enrolled_students WHERE student_id = ? LIMIT 1');
                $ins = $mysqli->prepare('INSERT INTO enrolled_students (student_id, full_name, course, college, year_level, section, is_active, added_at) VALUES (?, ?, ?, ?, ?, ?, ?, NOW())');
                $upd = $mysqli->prepare('UPDATE enrolled_students SET full_name = ?, course = ?, college = ?, year_level = ?, section = ?, is_active = ?, updated_at = NOW() WHERE student_id = ?');

                $mysqli->begin_transaction();
                try {
                    while (($row = fgetcsv($handle)) !== false) {
                        if ($processed++ >= $maxRows) break;
                        // map values
            if ($hasHeader) {
              $r = [];
              foreach ($expected as $i => $col) {
                if (isset($map[$col])) {
                  $r[$col] = isset($row[$map[$col]]) ? trim($row[$map[$col]]) : null;
                } else {
                  $r[$col] = null;
                }
              }
            } else {
              // assume order: student_id, full_name, course, college, year_level, section, is_active
              $r = [];
              $r['student_id'] = isset($row[0]) ? trim($row[0]) : null;
              $r['full_name'] = isset($row[1]) ? trim($row[1]) : null;
              $r['course'] = isset($row[2]) ? trim($row[2]) : null;
              $r['college'] = isset($row[3]) ? trim($row[3]) : null;
              $r['year_level'] = isset($row[4]) ? (is_numeric($row[4]) ? (int)$row[4] : null) : null;
              $r['section'] = isset($row[5]) ? trim($row[5]) : null;
              $r['is_active'] = isset($row[6]) ? (int)$row[6] : 1;
            }

                        // validate
                        if (empty($r['student_id']) || empty($r['full_name'])) {
                            $skipped++;
                            continue;
                        }

                        $year = isset($r['year_level']) && is_numeric($r['year_level']) ? (int)$r['year_level'] : null;
                        $active = isset($r['is_active']) ? ((int)$r['is_active'] ? 1 : 0) : 1;

                        // check existing
                        $sel->bind_param('s', $r['student_id']);
                        $sel->execute();
                        $res = $sel->get_result();
            if ($res && $res->num_rows > 0) {
              // update (full_name, course, college, year_level, section, is_active)
              $upd->bind_param('sssisis', $r['full_name'], $r['course'], $r['college'], $year, $r['section'], $active, $r['student_id']);
              if ($upd->execute()) $updated++; else $errors[] = 'Update failed for ' . $r['student_id'];
            } else {
              // insert (student_id, full_name, course, college, year_level, section, is_active)
              $ins->bind_param('ssssisi', $r['student_id'], $r['full_name'], $r['course'], $r['college'], $year, $r['section'], $active);
              if ($ins->execute()) $inserted++; else $errors[] = 'Insert failed for ' . $r['student_id'];
            }
                    }
                    $mysqli->commit();
                    $report = [
                        'processed' => $processed,
                        'inserted' => $inserted,
                        'updated' => $updated,
                        'skipped' => $skipped,
                        'errors' => $errors
                    ];
                } catch (Exception $e) {
                    $mysqli->rollback();
                    $report = ['error' => 'Exception: ' . $e->getMessage()];
                }

                $sel->close(); $ins->close(); $upd->close();
            }
            fclose($handle);
        }
    }
}

?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Enrolled Students - Admin</title>
  <link rel="stylesheet" href="css/index.css">
  <link rel="stylesheet" href="css/enrolled.css">
  <link rel="stylesheet" href="css/registrations.css">
</head>
<body>
  <div class="dashboard">
    <?php include __DIR__ . '/_sidebar.php'; ?>
    <div class="main">
      <div class="container">
    <h1>Enrolled Students (Canonical)</h1>
    <p class="muted">Upload a CSV to bulk add or update enrolled students used for admin verification.</p>

    <div class="actions">
      <a class="btn" href="enrolled_students.php?template=1">Download CSV template</a>
    </div>

  <form method="post" enctype="multipart/form-data" class="upload-form">
      <label for="csvfile">CSV file</label>
      <input type="file" id="csvfile" name="csvfile" accept="text/csv,application/vnd.ms-excel,.csv" required>
      <div style="margin-top:12px">
    <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrf) ?>">
    <button class="btn" type="submit">Upload and Import</button>
      </div>
    </form>

    <?php if ($report): ?>
      <div class="report">
        <?php if (isset($report['error'])): ?>
          <div class="error">Error: <?= htmlspecialchars($report['error']) ?></div>
        <?php else: ?>
          <ul>
            <li>Rows processed: <?= (int)$report['processed'] ?></li>
            <li>Inserted: <?= (int)$report['inserted'] ?></li>
            <li>Updated: <?= (int)$report['updated'] ?></li>
            <li>Skipped (invalid): <?= (int)$report['skipped'] ?></li>
          </ul>
          <?php if (!empty($report['errors'])): ?>
            <h4>Errors</h4>
            <ul>
              <?php foreach ($report['errors'] as $e): ?>
                <li><?= htmlspecialchars($e) ?></li>
              <?php endforeach; ?>
            </ul>
          <?php endif; ?>
        <?php endif; ?>
      </div>
    <?php endif; ?>

    <h2 style="margin-top:18px">Current enrolled students (recent)</h2>
    <table class="regs">
      <thead><tr><th>Student ID</th><th>Full name</th><th>Course</th><th>College</th><th>Year</th><th>Section</th><th>Active</th></tr></thead>
      <tbody>
        <?php
        $res = $mysqli->query("SELECT student_id, full_name, course, college, year_level, section, is_active FROM enrolled_students ORDER BY added_at DESC LIMIT 50");
        while ($r = $res->fetch_assoc()):
        ?>
        <tr>
          <td><?= htmlspecialchars($r['student_id']) ?></td>
          <td><?= htmlspecialchars($r['full_name']) ?></td>
          <td><?= htmlspecialchars($r['course']) ?></td>
          <td><?= htmlspecialchars($r['college'] ?? '') ?></td>
          <td><?= htmlspecialchars($r['year_level']) ?></td>
          <td><?= htmlspecialchars($r['section']) ?></td>
          <td><?= $r['is_active'] ? 'Yes' : 'No' ?></td>
        </tr>
        <?php endwhile; ?>
      </tbody>
    </table>

        </div>
      </div>
    </div>
  </body>
  </html>
