<?php
// Shared sidebar include for admin pages
$pconn = new mysqli("localhost", "root", "", "skillhivedb");
$pendingCount = 0;
if (!$pconn->connect_error) {
    $pr = $pconn->query("SELECT COUNT(*) AS c FROM pending_registrations WHERE status='pending'");
    $pendingCount = $pr ? (int)$pr->fetch_assoc()['c'] : 0;
    $pconn->close();
}
?>
<?php
// Ensure a session exists for logout CSRF token when possible
if (session_status() === PHP_SESSION_NONE) {
    @session_start();
}
if (empty($_SESSION['logout_csrf'])) {
    try { $_SESSION['logout_csrf'] = bin2hex(random_bytes(16)); } catch (Exception $e) { $_SESSION['logout_csrf'] = bin2hex(mt_rand()); }
}
?>
<aside class="sidebar" aria-label="Sidebar navigation">
    <div class="brand">
        <span class="logo">&#128187;</span>
        <span class="skillhive-brand">SkillHive</span>
    </div>
    <!-- Collapse button is always present; CSS controls visibility per viewport -->
    <button class="collapse-btn" title="Toggle sidebar" aria-label="Toggle sidebar" data-sidebar-toggle>&#9776;</button>
    <nav class="nav" role="navigation">
        <a href="dashboard.php" class="active"><span class="nav-icon">&#127968;</span><span>Dashboard</span></a>
        <a href="tutor-approval.php"><span class="nav-icon">&#128221;</span><span>Tutor Approval</span></a>
        <a href="pending_registrations.php"><span class="nav-icon">&#128221;</span><span>Pending Registrations</span><?php if ($pendingCount>0) echo ' <span class="badge">'.htmlspecialchars($pendingCount).'</span>'; ?></a>
        <a href="session-monitoring.php"><span class="nav-icon">&#128250;</span><span>Session Monitoring</span></a>
        <a href="analytics.php"><span class="nav-icon">&#128200;</span><span>Analytics</span></a>
        <a href="user-management.php"><span class="nav-icon">&#128101;</span><span>User Management</span></a>
        <a href="payments.php"><span class="nav-icon">&#128179;</span><span>Payments</span></a>
        <a href="reports.php"><span class="nav-icon">&#128196;</span><span>Reports</span></a>
        <a href="notifications.php"><span class="nav-icon">&#128276;</span><span>Notifications</span></a>
        <a href="compare_registrations.php"><span class="nav-icon">&#128269;</span><span>Compare Registrations</span></a>
    </nav>
    <form id="logoutForm" method="post" action="logout.php" style="margin:0">
        <input type="hidden" name="csrf_token" value="<?= htmlspecialchars($_SESSION['logout_csrf'] ?? '') ?>">
        <button type="submit" class="logout" aria-label="Logout"><span class="nav-icon">&#128682;</span><span>Logout</span></button>
    </form>
</aside>
<script>
    // Attach toggle handler when sidebar included in a page
    (function(){
        function attach(){
            var btn = document.querySelector('[data-sidebar-toggle]');
            var sidebar = document.querySelector('.sidebar');
            if (!btn || !sidebar) return;
            var collapsed = localStorage.getItem('admin.sidebar.collapsed') === '1';
            if (collapsed) sidebar.classList.add('collapsed');
            btn.addEventListener('click', function(){
                sidebar.classList.toggle('collapsed');
                localStorage.setItem('admin.sidebar.collapsed', sidebar.classList.contains('collapsed') ? '1' : '0');
            });
        }
        if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', attach); else attach();
    })();
</script>
<script>
    // Confirm logout before submitting the POST form
    (function(){
        function initConfirm(){
            var f = document.getElementById('logoutForm');
            if (!f) return;
            f.addEventListener('submit', function(e){
                var ok = confirm('Are you sure you want to log out?');
                if (!ok) e.preventDefault();
            });
        }
        if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', initConfirm); else initConfirm();
    })();
</script>
