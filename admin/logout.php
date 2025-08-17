<?php
// Logout script: accept only POST with valid CSRF token, then destroy session and redirect to login.php
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    echo 'Method Not Allowed';
    exit;
}
session_start();
$token = $_POST['csrf_token'] ?? '';
if (empty($token) || empty($_SESSION['logout_csrf']) || !hash_equals($_SESSION['logout_csrf'], $token)) {
    http_response_code(400);
    echo 'Invalid CSRF token';
    exit;
}
// Unset all session variables
$_SESSION = array();
// If there's a session cookie, expire it
if (ini_get('session.use_cookies')) {
    $params = session_get_cookie_params();
    setcookie(session_name(), '', time() - 42000,
        $params['path'], $params['domain'],
        $params['secure'], $params['httponly']
    );
}
// Finally destroy the session
session_destroy();
// Redirect to login page
header('Location: login.php');
exit;
?>
