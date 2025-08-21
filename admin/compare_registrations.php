<?php
// Admin page to compare pending_registrations with enrolled_students and suggest matches
// Requires same DB connection pattern as other admin pages
$dbHost = '127.0.0.1';
$dbUser = 'root';
$dbPass = '';
$dbName = 'skillhivedb';

session_start();

$mysqli = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($mysqli->connect_errno) {
    die('DB connection failed: ' . $mysqli->connect_error);
}

// CSRF token
if (empty($_SESSION['csrf_token'])) {
  $_SESSION['csrf_token'] = bin2hex(random_bytes(16));
}
$csrf = $_SESSION['csrf_token'];

// Audit log helper
function log_action($mysqli, $adminId, $pendingId, $enrolledId, $action, $notes = null) {
  $stmt = $mysqli->prepare('INSERT INTO reconciliation_log (pending_id, enrolled_id, admin_id, action, notes, created_at) VALUES (?, ?, ?, ?, ?, NOW())');
  if ($stmt) {
    $stmt->bind_param('iiiss', $pendingId, $enrolledId, $adminId, $action, $notes);
    $stmt->execute();
    $stmt->close();
  }
}

// Helper: normalize string for comparison
function normalize($s) {
  $s = trim($s);
  $s = preg_replace('/\s+/', ' ', $s);
  $s = preg_replace('/[^\p{L}0-9 ]/u', '', $s); // remove punctuation
  $s = mb_strtolower($s);
  return $s;
}

// Name similarity scoring using Levenshtein + token overlap -> 0..100
function name_similarity_score($a, $b) {
  $aN = normalize($a);
  $bN = normalize($b);
  if ($aN === '' || $bN === '') return 0;
  // exact
  if ($aN === $bN) return 100;
  // levenshtein percentage
  $lev = levenshtein($aN, $bN);
  $maxLen = max(mb_strlen($aN), mb_strlen($bN));
  $levScore = 0;
  if ($maxLen > 0) {
    $levScore = max(0, 100 - (int)(($lev / $maxLen) * 100));
  }
  // token overlap
  $at = array_filter(explode(' ', $aN));
  $bt = array_filter(explode(' ', $bN));
  $over = count(array_intersect($at, $bt));
  $tokenScore = min(30, $over * 10);
  // Combine: weight levenshtein 70%, tokens 30%
  $score = (int)round($levScore * 0.7 + $tokenScore * 0.3);
  return max(0, min(100, $score));
}

// Fetch pending rows
$pendingQ = $mysqli->query("SELECT * FROM pending_registrations WHERE status='pending' ORDER BY submitted_at DESC LIMIT 200");
$pendings = [];
if ($pendingQ) {
  while ($r = $pendingQ->fetch_assoc()) $pendings[] = $r;
}

// For each pending, try to find best enrolled candidate (student_id exact then name-based)
function find_best_match($mysqli, $pending) {
  $out = ['enrolled' => null, 'score' => 0, 'candidates' => []];
  $pid = $pending['id'];
  $p_sid = trim($pending['student_id']);
  $p_name = normalize($pending['full_name']);

  // 1) exact student_id match
  if ($p_sid !== '') {
    $stmt = $mysqli->prepare('SELECT * FROM enrolled_students WHERE TRIM(LOWER(student_id)) = TRIM(LOWER(?)) LIMIT 1');
    $stmt->bind_param('s', $p_sid);
    $stmt->execute();
    $res = $stmt->get_result();
    if ($res && $res->num_rows > 0) {
      $e = $res->fetch_assoc();
      $out['enrolled'] = $e;
      $out['score'] = 90; // high confidence for exact id
      $out['candidates'][] = $e;
      $stmt->close();
      return $out;
    }
    $stmt->close();
  }

  // 2) name-based candidates (SOUNDEX + LIKE)
  $tokens = explode(' ', $p_name);
  $like = '%' . implode('%', array_map(function($t){ return $t; }, $tokens)) . '%';
  $s = $mysqli->prepare('SELECT * FROM enrolled_students WHERE LOWER(full_name) LIKE ? OR SOUNDEX(full_name) = SOUNDEX(?) LIMIT 8');
  $s->bind_param('ss', $like, $pending['full_name']);
  $s->execute();
  $rset = $s->get_result();
  $cands = [];
  if ($rset) {
    while ($row = $rset->fetch_assoc()) {
      $cands[] = $row;
    }
  }
  $s->close();

  // score candidates with simple heuristics
  foreach ($cands as $c) {
    // Use Levenshtein-based scorer
    $score = name_similarity_score($pending['full_name'], $c['full_name']);
    // course/year match bonus
    if (!empty($pending['extra'])) {
      $ex = json_decode($pending['extra'], true);
      if (is_array($ex)) {
        if (isset($ex['course']) && !empty($ex['course']) && isset($c['course']) && strtolower($ex['course']) === strtolower($c['course'])) $score += 8;
        if (isset($ex['year_level']) && !empty($ex['year_level']) && isset($c['year_level']) && (int)$ex['year_level'] === (int)$c['year_level']) $score += 6;
      }
    }
    $score = min(100, (int)$score);
    $out['candidates'][] = ['row' => $c, 'score' => $score];
    if ($score > $out['score']) { $out['score'] = $score; $out['enrolled'] = $c; }
  }

  return $out;
}

$results = [];
foreach ($pendings as $p) {
  $results[$p['id']] = find_best_match($mysqli, $p);
}

// Handle actions: link/create/approve
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action'])) {
  // simple CSRF check
  if (empty($_POST['csrf_token']) || $_POST['csrf_token'] !== $_SESSION['csrf_token']) {
    http_response_code(400);
    // Helpful debug information when developing locally
    $posted = isset($_POST['csrf_token']) ? $_POST['csrf_token'] : '(none)';
    $expected = isset($_SESSION['csrf_token']) ? $_SESSION['csrf_token'] : '(none)';
    $sid = session_id();
    $cookie = isset($_COOKIE[session_name()]) ? $_COOKIE[session_name()] : '(no session cookie)';
    // Only reveal debug details on localhost to avoid leaking tokens in production
    $isLocal = (isset($_SERVER['REMOTE_ADDR']) && in_array($_SERVER['REMOTE_ADDR'], ['127.0.0.1','::1'])) || (isset($_SERVER['HTTP_HOST']) && strpos($_SERVER['HTTP_HOST'], 'localhost') !== false);
    if ($isLocal) {
      echo "Invalid CSRF token\nPosted: {$posted}\nExpected: {$expected}\nSession ID: {$sid}\nSession cookie: {$cookie}";
    } else {
      echo "Invalid CSRF token";
    }
    exit;
  }

  $action = $_POST['action'];
  $adminId = isset($_SESSION['admin_id']) ? $_SESSION['admin_id'] : null;

  if ($action === 'link' && isset($_POST['pending_id'], $_POST['enrolled_id'])) {
    $pending_id = (int)$_POST['pending_id'];
    $enrolled_id = (int)$_POST['enrolled_id'];
    $score = isset($_POST['score']) ? (int)$_POST['score'] : 0;
    $stmt = $mysqli->prepare('UPDATE pending_registrations SET matched_enrolled_id = ?, match_score = ?, auto_suggested = 0 WHERE id = ?');
    $stmt->bind_param('iii', $enrolled_id, $score, $pending_id);
    $stmt->execute();
    $stmt->close();
    log_action($mysqli, $adminId, $pending_id, $enrolled_id, 'link', 'manual link from compare UI');
  } elseif ($action === 'create_enrolled' && isset($_POST['pending_id'])) {
    // create enrolled_students from pending data, then link
    $pending_id = (int)$_POST['pending_id'];
    $pstmt = $mysqli->prepare('SELECT student_id, full_name, extra FROM pending_registrations WHERE id = ? LIMIT 1');
    $pstmt->bind_param('i', $pending_id);
    $pstmt->execute();
    $pres = $pstmt->get_result();
    $pending = $pres ? $pres->fetch_assoc() : null;
    $pstmt->close();
    if ($pending) {
      $sid = $pending['student_id'];
      $fname = $pending['full_name'];
      $course = null; $year = null; $section = null;
      if (!empty($pending['extra'])) {
        $ex = json_decode($pending['extra'], true);
        if (is_array($ex)) {
          $course = $ex['course'] ?? null;
          $year = isset($ex['year_level']) ? (int)$ex['year_level'] : null;
          $section = $ex['section'] ?? null;
        }
      }
      $ins = $mysqli->prepare('INSERT INTO enrolled_students (student_id, full_name, course, year_level, section, is_active, added_at) VALUES (?, ?, ?, ?, ?, 1, NOW())');
      $ins->bind_param('sssii', $sid, $fname, $course, $year, $section);
      $ins->execute();
      $newId = $mysqli->insert_id;
      $ins->close();
  $ust = $mysqli->prepare('UPDATE pending_registrations SET matched_enrolled_id = ?, match_score = ?, auto_suggested = 0 WHERE id = ?');
  $s = 85;
  $ust->bind_param('iii', $newId, $s, $pending_id);
  $ust->execute();
  $ust->close();
  log_action($mysqli, $adminId, $pending_id, $newId, 'create_enrolled', 'created enrolled from pending');
    }
  } elseif ($action === 'approve_and_create_user') {
    // Read pending_id and reuse the existing approve flow from pending_registrations.php
    $pending_id = isset($_POST['pending_id']) ? (int)$_POST['pending_id'] : null;
    // Reuse the existing approve flow from pending_registrations.php by redirecting to that page with a flag
    header('Location: pending_registrations.php' . ($pending_id ? '#id-' . $pending_id : ''));
    exit;
  }

  elseif ($action === 'bulk_auto_approve') {
    // Dry-run: find all pending with auto_suggested=1 or computed score >=85
  $approved = 0; $skipped = 0; $errors = [];
  $batchKey = bin2hex(random_bytes(8));
    // fetch candidates (either precomputed auto_suggested or compute via find_best_match)
    $pq = $mysqli->query("SELECT * FROM pending_registrations WHERE status='pending'");
    if ($pq) {
      while ($prow = $pq->fetch_assoc()) {
        $pid = (int)$prow['id'];
        $score = (int)$prow['match_score'];
        if ($prow['auto_suggested']) {
          // use stored suggestion
        } else {
          // compute quickly using the same heuristics
          $res = find_best_match($mysqli, $prow);
          $score = $res['score'] ?? 0;
          $candidate = $res['enrolled'] ?? null;
        }
          if ($score >= 85) {
          // create user/tutor now (reuse logic from pending_registrations.php)
          // load pending
          $pstmt = $mysqli->prepare('SELECT student_id, full_name, role, username, password_hash, extra FROM pending_registrations WHERE id = ? AND status = "pending"');
          $pstmt->bind_param('i', $pid);
          $pstmt->execute();
          $pres = $pstmt->get_result();
          $pend = $pres ? $pres->fetch_assoc() : null;
          $pstmt->close();
          if (!$pend) { $skipped++; continue; }

          // duplicate username check
          $chk = $mysqli->prepare('SELECT user_id FROM users WHERE username = ? LIMIT 1');
          $chk->bind_param('s', $pend['username']);
          $chk->execute();
          $cres = $chk->get_result();
          $existsUser = $cres && $cres->num_rows > 0;
          $chk->close();

          if ($existsUser) { $skipped++; continue; }

          // insert user and tutor inside a transaction
          $mysqli->begin_transaction();
          try {
            $email = null; $course = null; $year_level = null; $profile_pic = null;
            if (!empty($pend['extra'])) {
              $ex = json_decode($pend['extra'], true);
              if (is_array($ex)) { $email = $ex['email'] ?? null; $course = $ex['course'] ?? null; $year_level = isset($ex['year_level']) ? (int)$ex['year_level'] : null; $profile_pic = $ex['profile_pic_url'] ?? null; }
            }
            $status = 'active'; $is_verified = 0;
            $ustmt = $mysqli->prepare('INSERT INTO users (student_id_no, username, email, `PASSWORD`, full_name, role, `STATUS`, is_verified, course, year_level, profile_pic_url, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())');
            $ustmt->bind_param('ssssssiiiss', $pend['student_id'], $pend['username'], $email, $pend['password_hash'], $pend['full_name'], $pend['role'], $status, $is_verified, $course, $year_level, $profile_pic);
            $ustmt->execute();
            $userId = $mysqli->insert_id;
            $ustmt->close();

            $createdTutorId = null;
            if ($pend['role'] === 'tutor') {
              $tstatus = 'active';
              $tstmt = $mysqli->prepare('INSERT INTO tutors (`user_id`, `full_name`, `email`, `role`, `profile_pic_url`, `status`, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, NOW(), NOW())');
              $tstmt->bind_param('isssss', $userId, $pend['full_name'], $email, $pend['role'], $profile_pic, $tstatus);
              $tstmt->execute();
              $createdTutorId = $mysqli->insert_id;
              $tstmt->close();
            }

            // mark pending as approved
            $ust = $mysqli->prepare('UPDATE pending_registrations SET status = ?, reviewed_by = ?, reviewed_at = NOW(), review_notes = ? WHERE id = ?');
            $stat2 = 'approved'; $note = 'Auto-approved via bulk_auto_approve';
            $ust->bind_param('siss', $stat2, $adminId, $note, $pid);
            $ust->execute();
            $ust->close();

            // record shadow entry for rollback
            $shadowStmt = $mysqli->prepare('INSERT INTO approval_shadow (batch_key, pending_id, created_user_id, created_tutor_id, admin_id, created_at) VALUES (?, ?, ?, ?, ?, NOW())');
            $createdUserId = $userId ?? null;
            $createdTutorId = $createdTutorId ?? null;
            $shadowStmt->bind_param('siiii', $batchKey, $pid, $createdUserId, $createdTutorId, $adminId);
            $shadowStmt->execute();
            $shadowStmt->close();

            $mysqli->commit();
            $approved++;
            log_action($mysqli, $adminId, $pid, $candidate['id'] ?? null, 'auto_approve', 'auto-approved by bulk action; batch=' . $batchKey);
          } catch (Exception $e) {
            $mysqli->rollback();
            $errors[] = "{$pid}: {$e->getMessage()}";
          }
        }
      }
    }

    // show a quick summary to the admin
    $_SESSION['bulk_summary'] = ['approved' => $approved, 'skipped' => $skipped, 'errors' => $errors];
  }

  header('Location: compare_registrations.php');
  exit;
}

?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Compare Pending Registrations</title>
  <link rel="stylesheet" href="css/index.css">
  <link rel="stylesheet" href="css/compare.css">
</head>
<body>
  <div class="dashboard">
    <?php include __DIR__ . '/_sidebar.php'; ?>
    <div class="main">
      <div class="container">
    <h1>Compare Pending Registrations</h1>

    <p>Shows pending registrations with suggested matches from <code>enrolled_students</code>. Use Link to associate, Create Enrolled to add a new record, or Approve to continue to the approval flow.</p>
    <?php if (!empty($_SESSION['bulk_summary'])): $bs = $_SESSION['bulk_summary']; unset($_SESSION['bulk_summary']); ?>
      <div class="bulk-summary" style="background:#f3f4f6;padding:10px;border-radius:6px;margin-bottom:12px">
        <strong>Bulk auto-approve summary:</strong>
        Approved: <?= (int)$bs['approved'] ?> — Skipped: <?= (int)$bs['skipped'] ?>
        <?php if (!empty($bs['errors'])): ?>
          <div style="margin-top:6px;color:#a00">Errors:<br><?= htmlspecialchars(implode('<br>', $bs['errors'])) ?></div>
        <?php endif; ?>
      </div>
    <?php endif; ?>

    <?php if (empty($pendings)): ?>
      <p>No pending registrations.</p>
    <?php else: ?>
      <div class="bulk-actions">
        <form method="post" id="bulkForm" style="display:inline">
          <input type="hidden" name="action" value="bulk_auto_approve">
          <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrf) ?>">
          <button type="submit" class="btn">Auto-approve high-confidence (>=85)</button>
        </form>
        <span style="color:#666;font-size:0.95em">Tip: run the background matcher script for full coverage: <code>admin/scripts/compute_pending_matches.php</code></span>
      </div>
      <table class="compare">
        <thead>
          <tr><th>Pending ID</th><th>Student ID</th><th>Pending Name</th><th>Role</th><th>Suggested Match</th><th>Score</th><th>Actions</th></tr>
        </thead>
        <tbody>
        <?php foreach ($pendings as $p):
            $resItem = isset($results[$p['id']]) ? $results[$p['id']] : ['enrolled'=>null,'score'=>0,'candidates'=>[]];
            $best = $resItem['enrolled'] ?? null;
            $score = $resItem['score'] ?? 0;
        ?>
          <tr class="score-<?= max(0, min(100, $score)) ?>">
            <td><?= (int)$p['id'] ?></td>
            <td><?= htmlspecialchars($p['student_id']) ?></td>
            <td><?= htmlspecialchars($p['full_name']) ?></td>
            <td><?= htmlspecialchars($p['role']) ?></td>
            <td>
              <?php if ($best): ?>
                <div class="candidate">
                  <strong><?= htmlspecialchars($best['student_id']) ?> — <?= htmlspecialchars($best['full_name']) ?></strong>
                  <div class="meta">Course: <?= htmlspecialchars($best['course']) ?> • Year: <?= htmlspecialchars($best['year_level']) ?></div>
                </div>
              <?php else: ?>
                <em>No suggested match</em>
              <?php endif; ?>
            </td>
            <td class="score-cell"><?= (int)$score ?></td>
            <td class="actions">
              <?php if ($best): ?>
                <form method="post" style="display:inline">
                  <input type="hidden" name="action" value="link">
                  <input type="hidden" name="pending_id" value="<?= (int)$p['id'] ?>">
                  <input type="hidden" name="enrolled_id" value="<?= (int)$best['id'] ?>">
                  <input type="hidden" name="score" value="<?= (int)$score ?>">
                  <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrf) ?>">
                  <button class="btn">Link</button>
                </form>
              <?php endif; ?>

              <form method="post" style="display:inline">
                <input type="hidden" name="action" value="create_enrolled">
                <input type="hidden" name="pending_id" value="<?= (int)$p['id'] ?>">
                <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrf) ?>">
                <button class="btn">Create Enrolled</button>
              </form>

              <form method="post" style="display:inline">
                <input type="hidden" name="action" value="approve_and_create_user">
                <input type="hidden" name="pending_id" value="<?= (int)$p['id'] ?>">
                <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrf) ?>">
                <button class="btn confirm">Approve →</button>
              </form>
            </td>
          </tr>
        <?php endforeach; ?>
        </tbody>
      </table>
    <?php endif; ?>
      </div>
    </div>
  </div>
</body>
</html>
