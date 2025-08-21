<?php
// Simple admin page to view and manage pending registrations
// WARNING: This file does not implement authentication. Place behind your admin login.

$dbHost = '127.0.0.1';
$dbUser = 'root';
$dbPass = '';
$dbName = 'skillhivedb';

session_start();

// Ensure CSRF token is present for POST forms
if (empty($_SESSION['csrf_token'])) {
  try { $_SESSION['csrf_token'] = bin2hex(random_bytes(16)); } catch (Exception $e) { $_SESSION['csrf_token'] = bin2hex(mt_rand()); }
}
$csrf = $_SESSION['csrf_token'];

// Require admin session; fall back to Basic Auth if no session
if (empty($_SESSION['admin_logged_in'])) {
  // basic auth fallback (insecure, but helpful for quick setup)
  if (!isset($_SERVER['PHP_AUTH_USER'])) {
    header('WWW-Authenticate: Basic realm="Admin area"');
    header('HTTP/1.0 401 Unauthorized');
    echo 'Authentication required.';
    exit;
  } else {
    // basic auth provided; try to look up admin by username (email)
    $authUser = $_SERVER['PHP_AUTH_USER'];
    $authPass = $_SERVER['PHP_AUTH_PW'] ?? '';
    $as = $mysqli->real_escape_string($authUser);
    $ap = $mysqli->real_escape_string($authPass);
    $q = $mysqli->query("SELECT user_id FROM users WHERE role='admin' AND email='".$as."' AND PASSWORD='".$ap."' LIMIT 1");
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

$mysqli = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($mysqli->connect_errno) {
    die('DB connection failed: ' . $mysqli->connect_error);
}

// Handle approve/reject actions
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action'], $_POST['id'])) {
  // CSRF validation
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
      echo "Invalid CSRF token";
    }
    exit;
  }
  $id = (int)$_POST['id'];
  $actionReq = $_POST['action'];
  $notes = isset($_POST['notes']) ? $_POST['notes'] : null;

  if ($actionReq === 'approve') {
    // Load the pending registration
    $pstmt = $mysqli->prepare('SELECT student_id, full_name, role, username, password_hash, extra FROM pending_registrations WHERE id = ? AND status = "pending"');
    $pstmt->bind_param('i', $id);
    $pstmt->execute();
    $pres = $pstmt->get_result();
    $pending = $pres ? $pres->fetch_assoc() : null;
    $pstmt->close();

    if ($pending) {
      $student_id = $pending['student_id'];
      $full_name = $pending['full_name'];
      $role = $pending['role'];
      $username = $pending['username'];
      $password_hash = $pending['password_hash'];
      $extra = $pending['extra'];

      // try to pull common fields from extra JSON if present
      $email = null;
      $course = null;
      $year_level = null;
      $profile_pic = null;
      if ($extra) {
        $decoded = json_decode($extra, true);
        if (is_array($decoded)) {
          if (isset($decoded['email'])) $email = $decoded['email'];
          if (isset($decoded['course'])) $course = $decoded['course'];
          if (isset($decoded['year_level'])) $year_level = (int)$decoded['year_level'];
          if (isset($decoded['profile_pic_url'])) $profile_pic = $decoded['profile_pic_url'];
        }
      }

            // Check duplicates in users
            $chk = $mysqli->prepare('SELECT user_id FROM users WHERE username = ? LIMIT 1');
      $chk->bind_param('s', $username);
      $chk->execute();
      $cres = $chk->get_result();
      $existsUser = $cres && $cres->num_rows > 0;
      $chk->close();

      if ($existsUser) {
        // Username already exists in users -> reject with note
        $note = 'Username already exists in users';
        $ust = $mysqli->prepare('UPDATE pending_registrations SET status = ?, reviewed_by = NULL, reviewed_at = NOW(), review_notes = ? WHERE id = ?');
        $stat = 'rejected';
        $ust->bind_param('ssi', $stat, $note, $id);
        $ust->execute();
        $ust->close();
      } else {
        // Create user (and tutor if needed) inside a transaction
        $mysqli->begin_transaction();
        try {
          $status = 'active';
          $is_verified = 0;
          $ustmt = $mysqli->prepare('INSERT INTO users (student_id_no, username, email, `PASSWORD`, full_name, role, `STATUS`, is_verified, course, year_level, profile_pic_url, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())');
          $ustmt->bind_param('ssssssiiiss', $student_id, $username, $email, $password_hash, $full_name, $role, $status, $is_verified, $course, $year_level, $profile_pic);
          $ustmt->execute();
          $userId = $mysqli->insert_id;
          $ustmt->close();

          if ($role === 'tutor') {
            $tstatus = 'active';
            $tstmt = $mysqli->prepare('INSERT INTO tutors (`user_id`, `full_name`, `email`, `role`, `profile_pic_url`, `status`, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, NOW(), NOW())');
            $tstmt->bind_param('isssss', $userId, $full_name, $email, $role, $profile_pic, $tstatus);
            $tstmt->execute();
            $tstmt->close();
          }

          // mark pending as approved
          $adminId = isset($_SESSION['admin_id']) ? $_SESSION['admin_id'] : null;
          $ust = $mysqli->prepare('UPDATE pending_registrations SET status = ?, reviewed_by = ?, reviewed_at = NOW(), review_notes = ? WHERE id = ?');
          $stat2 = 'approved';
          $ust->bind_param('siss', $stat2, $adminId, $notes, $id);
          $ust->execute();
          $ust->close();

          $mysqli->commit();
        } catch (Exception $e) {
          $mysqli->rollback();
          // update pending with error note
          $errNote = 'Error during approval: ' . $e->getMessage();
          $est = $mysqli->prepare('UPDATE pending_registrations SET status = ?, reviewed_by = ?, reviewed_at = NOW(), review_notes = ? WHERE id = ?');
          $estat = 'rejected';
          $nullAdmin = null;
          $est->bind_param('siss', $estat, $nullAdmin, $errNote, $id);
          $est->execute();
          $est->close();
        }
      }
    }
  } else {
    // reject
    $stmt = $mysqli->prepare('UPDATE pending_registrations SET status = ?, reviewed_by = NULL, reviewed_at = NOW(), review_notes = ? WHERE id = ?');
    $stat = 'rejected';
    if ($stmt) {
      $stmt->bind_param('ssi', $stat, $notes, $id);
      $stmt->execute();
      $stmt->close();
    }
  }

  // Redirect to avoid reposts
  header('Location: pending_registrations.php');
  exit;
}

 $res = $mysqli->query("SELECT * FROM pending_registrations WHERE status='pending' ORDER BY submitted_at DESC");

?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Pending Registrations - Admin</title>
  <!-- shared admin styles -->
  <link rel="stylesheet" href="css/index.css">
  <!-- page-specific styles (kept after shared so it can override) -->
  <link rel="stylesheet" href="css/registrations.css">
</head>
<body>
  <div class="dashboard">
    <?php include __DIR__ . '/_sidebar.php'; ?>
    <div class="main">
      <header class="topbar" aria-label="Top bar">
        <div class="left"><span class="admin">&#128100; Pending Registrations</span></div>
        <div class="actions">
          <button class="alert" aria-label="Notifications">&#128276;</button>
          <button class="settings" aria-label="Settings">&#9881;</button>
        </div>
      </header>
      <main class="content">
        <div class="container">
          <h1>Pending Registrations</h1>
          <?php if (!$res || $res->num_rows === 0): ?>
            <p class="empty">No pending registrations.</p>
          <?php else: ?>
            <table class="regs">
              <thead>
                <tr><th>ID</th><th>Student ID</th><th>Full Name</th><th>Role</th><th>Username</th><th>Submitted</th><th>Actions</th></tr>
              </thead>
              <tbody>
              <?php while ($row = $res->fetch_assoc()): ?>
                <tr id="row-<?= (int)$row['id'] ?>">
                  <td><?= htmlspecialchars($row['id']) ?></td>
                  <td><?= htmlspecialchars($row['student_id']) ?></td>
                  <td><?= htmlspecialchars($row['full_name']) ?></td>
                  <td><?= htmlspecialchars($row['role']) ?></td>
                  <td><?= htmlspecialchars($row['username']) ?></td>
                  <td><?= htmlspecialchars($row['submitted_at']) ?></td>
                  <td>
                    <form method="post" style="display:inline">
                      <input type="hidden" name="id" value="<?= (int)$row['id'] ?>">
                      <input type="hidden" name="action" value="approve">
                      <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrf) ?>">
                      <button class="btn approve">Approve</button>
                    </form>
                    <button class="btn toggle-reject" data-id="<?= (int)$row['id'] ?>">Reject</button>
                  </td>
                </tr>
              <?php endwhile; ?>
              </tbody>
            </table>
          <?php endif; ?>

          <!-- Reject popover (non-blocking). Will be positioned next to the row/button. -->
          <div id="rejectBox" class="popover" style="display:none; position:absolute;">
            <div class="popover-content">
              <h3 style="margin:0 0 8px 0">Reject Registration</h3>
              <form method="post">
                <input type="hidden" name="id" id="rejectId" value="">
                <input type="hidden" name="action" value="reject">
                <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($csrf) ?>">
                <label style="display:block;margin-bottom:6px;font-size:0.95em;color:#333">Notes (optional)</label>
                <textarea name="notes" rows="4" style="width:100%;box-sizing:border-box;padding:6px;margin-bottom:8px"></textarea>
                <div class="modal-actions" style="text-align:right">
                  <button type="submit" class="btn reject">Confirm Reject</button>
                  <button type="button" class="btn" id="cancelReject">Cancel</button>
                </div>
              </form>
            </div>
          </div>

        </div>
      </main>
    </div>
  </div>

  <script>
    // Helper: open reject popover positioned near anchorElement and highlight row
    function openRejectPopover(id, anchorElement) {
      var pop = document.getElementById('rejectBox');
      var row = document.getElementById('row-' + id);
      document.getElementById('rejectId').value = id;
      if (row) {
        row.scrollIntoView({ behavior: 'smooth', block: 'center' });
      }
      // wait a bit for smooth scroll to move
      setTimeout(function(){
        // position relative to anchor or row
        var anchor = anchorElement || (row ? row : document.body);
        var rect = anchor.getBoundingClientRect();
        var popWidth = 360; // CSS width
        var left = window.scrollX + rect.left;
        var top = window.scrollY + rect.bottom + 8;
        // avoid right overflow
        var maxRight = window.scrollX + window.innerWidth - 12;
        if (left + popWidth > maxRight) left = Math.max(window.scrollX + 12, maxRight - popWidth);
        pop.style.left = left + 'px';
        pop.style.top = top + 'px';
        pop.style.display = 'block';
        // highlight row briefly
        if (row) {
          row.classList.add('highlight');
          setTimeout(function(){ row.classList.remove('highlight'); }, 1800);
        }
      }, 350);
    }

    document.querySelectorAll('.toggle-reject').forEach(function(b){
      b.addEventListener('click', function(e){
        var id = this.getAttribute('data-id');
        openRejectPopover(id, this);
      });
    });

    var cancel = document.getElementById('cancelReject');
    if (cancel) cancel.addEventListener('click', function(){
      document.getElementById('rejectBox').style.display = 'none';
    });

    // close popover when clicking outside
    document.addEventListener('click', function(ev){
      var pop = document.getElementById('rejectBox');
      if (!pop || pop.style.display !== 'block') return;
      var withinPopover = pop.contains(ev.target);
      var isToggle = ev.target.closest('.toggle-reject');
      if (!withinPopover && !isToggle) {
        pop.style.display = 'none';
      }
    });

    // Approve confirmation prompt
    document.querySelectorAll('button.approve').forEach(function(b){
      b.addEventListener('click', function(e){
        e.preventDefault();
        var row = b.closest('tr');
        var name = '';
        if (row) {
          var cell = row.querySelector('td:nth-child(3)');
          name = cell ? cell.innerText.trim() : '';
        }
        var ok = confirm('Approve registration for ' + (name || 'this user') + '?');
        if (ok) {
          b.closest('form').submit();
        }
      });
    });

    // Auto-open popover if URL fragment points to an id, e.g. #reject-123 or #id-123
    (function(){
      var frag = window.location.hash || '';
      if (!frag) return;
      var m = frag.match(/#reject-(\d+)/) || frag.match(/#id-(\d+)/);
      if (m && m[1]) {
        var id = m[1];
        var btn = document.querySelector('.toggle-reject[data-id="' + id + '"]');
        var row = document.getElementById('row-' + id);
        if (row) row.scrollIntoView({ behavior: 'smooth', block: 'center' });
        // open after scroll
        setTimeout(function(){
          if (btn) btn.click();
          else openRejectPopover(id, row);
        }, 350);
      }
    })();
  </script>

</body>
</html>
