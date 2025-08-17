
<?php
session_start();
$error = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $email = $_POST['email'] ?? '';
    $password = $_POST['password'] ?? '';

    $conn = new mysqli("localhost", "root", "", "skillhivedb");
    if ($conn->connect_error) {
        die("Connection failed: " . $conn->connect_error);
    }

    $email = $conn->real_escape_string($email);
    $password = $conn->real_escape_string($password);

    $sql = "SELECT * FROM users WHERE role='admin' AND email='$email' AND PASSWORD='$password' LIMIT 1";
    $result = $conn->query($sql);

    if ($result && $result->num_rows === 1) {
        $row = $result->fetch_assoc();
        $_SESSION['admin_logged_in'] = true;
        // store admin id for reviewed_by references
        $_SESSION['admin_id'] = $row['user_id'] ?? null;
        header("Location: dashboard.php");
        exit;
    } else {
        $error = "Invalid email, password, or not an admin.";
    }
    $conn->close();
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin Login</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <!-- shared admin styles (login uses a simplified layout but loading shared vars helps) -->
    <link rel="stylesheet" href="css/index.css">
    <link rel="stylesheet" href="css/login.css">
</head>
<body>
    <div class="login-container">
        <div class="login-logo">&#128187;</div>
        <div class="login-title">SkillHive Admin Login</div>
        <form class="login-form" method="post" autocomplete="off">
            <div>
                <label for="email">Email</label>
                <input id="email" name="email" type="email" required autocomplete="email" style="width:90%;padding:0.9em 1em;border-radius:var(--button-radius);border:1.5px solid var(--border);font-size:1.08rem;font-family:'Montserrat','Segoe UI',Arial,sans-serif;background:#f7fafc;margin-bottom:0.7em;font-weight:400;color:#23395d;transition:border 0.18s;">
            </div>
            <div>
                <label for="password">Password</label>
                <input id="password" name="password" type="password" required autocomplete="current-password">
            </div>
            <?php if (!empty($error)): ?>
                <div class="login-error" style="display:block;"><?php echo htmlspecialchars($error); ?></div>
            <?php endif; ?>
            <button class="login-btn" type="submit">Log In</button>
        </form>
    </div>
</body>
</html>
