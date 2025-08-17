<?php
// CLI script: compute and persist suggested matches for pending_registrations
// Run: php compute_pending_matches.php
$dbHost = '127.0.0.1';
$dbUser = 'root';
$dbPass = '';
$dbName = 'skillhivedb';

$mysqli = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($mysqli->connect_errno) {
  echo "DB connect failed: " . $mysqli->connect_error . PHP_EOL;
  exit(1);
}

function normalize($s) {
  $s = trim($s);
  $s = preg_replace('/\s+/', ' ', $s);
  $s = preg_replace('/[^\p{L}0-9 ]/u', '', $s);
  $s = mb_strtolower($s);
  return $s;
}

function name_similarity_score($a, $b) {
  $aN = normalize($a);
  $bN = normalize($b);
  if ($aN === '' || $bN === '') return 0;
  if ($aN === $bN) return 100;
  $lev = levenshtein($aN, $bN);
  $maxLen = max(mb_strlen($aN), mb_strlen($bN));
  $levScore = 0;
  if ($maxLen > 0) {
    $levScore = max(0, 100 - (int)(($lev / $maxLen) * 100));
  }
  $at = array_filter(explode(' ', $aN));
  $bt = array_filter(explode(' ', $bN));
  $over = count(array_intersect($at, $bt));
  $tokenScore = min(30, $over * 10);
  $score = (int)round($levScore * 0.7 + $tokenScore * 0.3);
  return max(0, min(100, $score));
}

$pendingQ = $mysqli->query("SELECT * FROM pending_registrations WHERE status='pending' LIMIT 1000");
if (!$pendingQ) {
  echo "No pending rows or query failed" . PHP_EOL;
  exit(0);
}

while ($p = $pendingQ->fetch_assoc()) {
  $pid = (int)$p['id'];
  $p_sid = trim($p['student_id']);
  $p_name = normalize($p['full_name']);
  $bestScore = 0;
  $bestId = null;

  if ($p_sid !== '') {
    $stmt = $mysqli->prepare('SELECT id FROM enrolled_students WHERE TRIM(LOWER(student_id)) = TRIM(LOWER(?)) LIMIT 1');
    $stmt->bind_param('s', $p_sid);
    $stmt->execute();
    $res = $stmt->get_result();
    if ($res && $res->num_rows > 0) {
      $e = $res->fetch_assoc();
      $bestScore = 90; $bestId = (int)$e['id'];
      $stmt->close();
    } else {
      $stmt->close();
    }
  }

  if (!$bestId) {
    // name-based search
    $like = '%' . str_replace(' ', '%', $p_name) . '%';
    $s = $mysqli->prepare('SELECT id, full_name, course, year_level FROM enrolled_students WHERE LOWER(full_name) LIKE ? OR SOUNDEX(full_name) = SOUNDEX(?) LIMIT 12');
    $s->bind_param('ss', $like, $p['full_name']);
    $s->execute();
    $rset = $s->get_result();
    if ($rset) {
      while ($c = $rset->fetch_assoc()) {
        $score = name_similarity_score($p['full_name'], $c['full_name']);
        // TODO: course/year scoring from pending.extra if available
        if ($score > $bestScore) { $bestScore = $score; $bestId = (int)$c['id']; }
      }
    }
    $s->close();
  }

  if ($bestId) {
    $u = $mysqli->prepare('UPDATE pending_registrations SET matched_enrolled_id = ?, match_score = ?, auto_suggested = 1 WHERE id = ?');
    $u->bind_param('iii', $bestId, $bestScore, $pid);
    $u->execute();
    $u->close();
  // log suggestion
  $log = $mysqli->prepare('INSERT INTO reconciliation_log (pending_id, enrolled_id, admin_id, action, notes, created_at) VALUES (?, ?, NULL, ?, ?, NOW())');
  $act = 'suggested';
  $note = 'Auto-suggested by compute_pending_matches script';
  if ($log) { $log->bind_param('iiss', $pid, $bestId, $act, $note); $log->execute(); $log->close(); }
  echo "Pending {$pid} -> enrolled {$bestId} (score={$bestScore})\n";
  } else {
    echo "Pending {$pid} -> no candidate\n";
  }
}

$mysqli->close();

echo "Done\n";
