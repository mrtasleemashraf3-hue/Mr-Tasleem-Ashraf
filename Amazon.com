<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Seller Wallet Portal</title>
  <style>
    :root {
      --bg: #0f172a;
      --card: #1e293b;
      --text: #f8fafc;
      --muted: #94a3b8;
      --accent: #38bdf8;
      --ok: #22c55e;
      --warn: #f59e0b;
      --err: #ef4444;
      --border: #334155;
    }
    * { box-sizing: border-box; font-family: system-ui, -apple-system, sans-serif; }
    body { margin: 0; background: var(--bg); color: var(--text); padding: 16px; }
    .wrap { max-width: 920px; margin: 0 auto; }
    .card { background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 18px; margin-bottom: 16px; }
    .row { display: flex; flex-wrap: wrap; gap: 12px; }
    .col { flex: 1 1 260px; }
    h1, h2, h3 { margin: 0 0 10px; }
    .muted { color: var(--muted); font-size: 13px; }
    label { display: block; font-size: 13px; margin: 8px 0 4px; color: var(--muted); }
    input, select, textarea {
      width: 100%; padding: 10px; border-radius: 8px;
      border: 1px solid var(--border); background: #0f172a; color: var(--text);
    }
    button {
      margin-top: 12px; padding: 10px 16px; border: 0; border-radius: 8px;
      background: var(--accent); color: #0f172a; font-weight: 700; cursor: pointer;
    }
    button.secondary { background: #334155; color: var(--text); }
    .tabs { display: flex; gap: 8px; margin-bottom: 12px; }
    .tabs button { margin-top: 0; }
    .hidden { display: none; }
    .msg { margin-top: 10px; padding: 10px; border-radius: 8px; font-size: 13px; background: #0f172a; border: 1px solid var(--border); }
    .ok { border-color: var(--ok); color: #86efac; }
    .err { border-color: var(--err); color: #fca5a5; }
    .balance { font-size: 28px; font-weight: 800; color: var(--ok); }
    table { width: 100%; border-collapse: collapse; font-size: 13px; }
    th, td { text-align: left; padding: 8px; border-bottom: 1px solid var(--border); }
    .topbar { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
  </style>
</head>
<body>
  <div class="wrap">
    <div class="card topbar">
      <div>
        <h1>Seller Wallet Portal</h1>
        <div class="muted">Demo state &amp; ledger (localStorage). Real payouts/emails require backend/Edge Functions.</div>
      </div>
      <div id="sessionBar" class="hidden">
        <span id="sessionUser" class="muted"></span>
        <button class="secondary" onclick="handleLogout()">Logout</button>
      </div>
    </div>

    <!-- AUTH SECTION -->
    <div id="authSection" class="card">
      <div class="tabs">
        <button id="tabLogin" onclick="switchAuthTab('login')">Login</button>
        <button id="tabSignup" class="secondary" onclick="switchAuthTab('signup')">Sign Up</button>
      </div>

      <form id="loginForm" onsubmit="handleLogin(event)">
        <h2>Login</h2>
        <label>Email</label>
        <input type="email" id="loginEmail" required />
        <label>Password</label>
        <input type="password" id="loginPassword" required />
        <button type="submit">Login</button>
      </form>

      <form id="signupForm" class="hidden" onsubmit="handleSignUp(event)">
        <h2>Sign Up</h2>
        <div class="row">
          <div class="col">
            <label>First Name</label>
            <input type="text" id="signupFirst" required />
          </div>
          <div class="col">
            <label>Last Name</label>
            <input type="text" id="signupLast" required />
          </div>
        </div>
        <label>Email</label>
        <input type="email" id="signupEmail" required />
        <label>Password</label>
        <input type="password" id="signupPassword" minlength="6" required />
        <button type="submit">Create Account</button>
      </form>

      <div id="authMsg" class="msg hidden"></div>
    </div>

    <!-- DASHBOARD SECTION -->
    <div id="dashboardSection" class="hidden">
      <div class="card">
        <div class="muted">Available Balance (Demo)</div>
        <div id="balanceDisplay" class="balance">$0.00</div>
      </div>

      <div class="row">
        <div class="col card">
          <h3>Deposit</h3>
          <form onsubmit="handleDeposit(event)">
            <label>Amount (USD)</label>
            <input type="number" id="depositAmount" min="1" step="0.01" required />
            <label>Method</label>
            <select id="depositMethod">
              <option value="Card">Card</option>
              <option value="USDT">USDT</option>
              <option value="Bank">Bank</option>
            </select>
            <button type="submit">Record Deposit</button>
          </form>
        </div>

        <div class="col card">
          <h3>Withdrawal</h3>
          <form onsubmit="handleWithdraw(event)">
            <label>Amount (USD)</label>
            <input type="number" id="withdrawAmount" min="1" step="0.01" required />
            <label>Destination (IBAN / Wallet / Email)</label>
            <input type="text" id="withdrawDest" required />
            <button type="submit">Request Withdrawal</button>
          </form>
        </div>
      </div>

      <div class="card">
        <h3>Payment Receipt / Email Draft</h3>
        <form onsubmit="handleEmailReceipt(event)">
          <div class="row">
            <div class="col">
              <label>Recipient Email</label>
              <input type="email" id="receiptEmail" required />
            </div>
            <div class="col">
              <label>Amount (USD)</label>
              <input type="number" id="receiptAmount" min="0.01" step="0.01" required />
            </div>
          </div>
          <label>Note / Reference</label>
          <textarea id="receiptNote" rows="2" placeholder="Order #1001 payout receipt"></textarea>
          <button type="submit">Generate &amp; Log Receipt</button>
          <button type="button" class="secondary" onclick="openMailto()">Open in Mail App</button>
        </form>
        <div id="dashMsg" class="msg hidden"></div>
      </div>

      <div class="card">
        <h3>Ledger</h3>
        <table>
          <thead>
            <tr><th>Time</th><th>Type</th><th>Details</th><th>Amount</th></tr>
          </thead>
          <tbody id="ledgerBody"></tbody>
        </table>
      </div>
    </div>
  </div>

  <script>
    const SUPABASE_CONFIG = {
      url: "https://epdwiroffbeqiajwphfq.supabase.co",
      anonKey: "" // Optional: keep secret/service_role keys off the client
    };

    const KEYS = {
      users: "swp_users_v1",
      session: "swp_session_v1"
    };

    function getUsers() {
      return JSON.parse(localStorage.getItem(KEYS.users) || "{}");
    }
    function saveUsers(users) {
      localStorage.setItem(KEYS.users, JSON.stringify(users));
    }
    function getSessionEmail() {
      return localStorage.getItem(KEYS.session);
    }
    function setSessionEmail(email) {
      if (email) localStorage.setItem(KEYS.session, email);
      else localStorage.removeItem(KEYS.session);
    }

    function showMsg(elId, text, isErr = false) {
      const el = document.getElementById(elId);
      el.textContent = text;
      el.className = "msg " + (isErr ? "err" : "ok");
      el.classList.remove("hidden");
    }

    function switchAuthTab(tab) {
      const isLogin = tab === "login";
      document.getElementById("loginForm").classList.toggle("hidden", !isLogin);
      document.getElementById("signupForm").classList.toggle("hidden", isLogin);
      document.getElementById("tabLogin").className = isLogin ? "" : "secondary";
      document.getElementById("tabSignup").className = isLogin ? "secondary" : "";
      document.getElementById("authMsg").classList.add("hidden");
    }

    function handleSignUp(e) {
      e.preventDefault();
      const first = document.getElementById("signupFirst").value.trim();
      const last = document.getElementById("signupLast").value.trim();
      const email = document.getElementById("signupEmail").value.trim().toLowerCase();
      const password = document.getElementById("signupPassword").value;

      const users = getUsers();
      if (users[email]) {
        return showMsg("authMsg", "Account already exists for this email.", true);
      }
      users[email] = {
        name: `${first} ${last}`.trim(),
        email,
        password,
        balance: 0,
        ledger: []
      };
      saveUsers(users);
      setSessionEmail(email);
      render();
    }

    function handleLogin(e) {
      e.preventDefault();
      const email = document.getElementById("loginEmail").value.trim().toLowerCase();
      const password = document.getElementById("loginPassword").value;
      const users = getUsers();
      const user = users[email];
      if (!user || user.password !== password) {
        return showMsg("authMsg", "Invalid email or password.", true);
      }
      setSessionEmail(email);
      render();
    }

    function handleLogout() {
      setSessionEmail(null);
      render();
    }

    function currentUser() {
      const email = getSessionEmail();
      if (!email) return null;
      const users = getUsers();
      return users[email] ? { users, user: users[email] } : null;
    }

    function handleDeposit(e) {
      e.preventDefault();
      const ctx = currentUser();
      if (!ctx) return;
      const amt = Number(document.getElementById("depositAmount").value);
      const method = document.getElementById("depositMethod").value;
      if (!(amt > 0)) return;

      ctx.user.balance = Number((ctx.user.balance + amt).toFixed(2));
      ctx.user.ledger.unshift({
        time: new Date().toLocaleString(),
        type: "Deposit",
        details: method,
        amount: `+$${amt.toFixed(2)}`
      });
      saveUsers(ctx.users);
      e.target.reset();
      showMsg("dashMsg", `Deposit of $${amt.toFixed(2)} recorded.`);
      render();
    }

    function handleWithdraw(e) {
      e.preventDefault();
      const ctx = currentUser();
      if (!ctx) return;
      const amt = Number(document.getElementById("withdrawAmount").value);
      const dest = document.getElementById("withdrawDest").value.trim();
      if (!(amt > 0)) return;
      if (amt > ctx.user.balance) {
        return showMsg("dashMsg", "Insufficient balance for withdrawal.", true);
      }

      ctx.user.balance = Number((ctx.user.balance - amt).toFixed(2));
      ctx.user.ledger.unshift({
        time: new Date().toLocaleString(),
        type: "Withdrawal",
        details: dest,
        amount: `-$${amt.toFixed(2)}`
      });
      saveUsers(ctx.users);
      e.target.reset();
      showMsg("dashMsg", `Withdrawal request of $${amt.toFixed(2)} recorded.`);
      render();
    }

    function handleEmailReceipt(e) {
      e.preventDefault();
      const ctx = currentUser();
      if (!ctx) return;
      const to = document.getElementById("receiptEmail").value.trim();
      const amt = Number(document.getElementById("receiptAmount").value);
      const note = document.getElementById("receiptNote").value.trim();

      ctx.user.ledger.unshift({
        time: new Date().toLocaleString(),
        type: "Receipt Logged",
        details: `${to}${note ? " — " + note : ""}`,
        amount: `$${amt.toFixed(2)}`
      });
      saveUsers(ctx.users);
      showMsg("dashMsg", `Receipt logged for ${to} ($${amt.toFixed(2)}). Use "Open in Mail App" to send via your email client.`);
      render();
    }

    function openMailto() {
      const to = encodeURIComponent(document.getElementById("receiptEmail").value.trim());
      const amt = document.getElementById("receiptAmount").value || "0.00";
      const note = encodeURIComponent(document.getElementById("receiptNote").value.trim());
      const subject = encodeURIComponent(`Payment Receipt - $${amt}`);
      const body = encodeURIComponent(`Amount: $${amt}\nNote: ${decodeURIComponent(note)}`);
      window.location.href = `mailto:${to}?subject=${subject}&body=${body}`;
    }

    function render() {
      const ctx = currentUser();
      const isAuthed = Boolean(ctx);
      document.getElementById("authSection").classList.toggle("hidden", isAuthed);
      document.getElementById("dashboardSection").classList.toggle("hidden", !isAuthed);
      document.getElementById("sessionBar").classList.toggle("hidden", !isAuthed);

      if (!isAuthed) return;
      document.getElementById("sessionUser").textContent = `${ctx.user.name} (${ctx.user.email})`;
      document.getElementById("balanceDisplay").textContent = `$${ctx.user.balance.toFixed(2)}`;

      const tbody = document.getElementById("ledgerBody");
      tbody.innerHTML = ctx.user.ledger.map(row => `
        <tr>
          <td>${row.time}</td>
          <td>${row.type}</td>
          <td>${row.details}</td>
          <td>${row.amount}</td>
        </tr>
      `).join("") || `<tr><td colspan="4" class="muted">No transactions yet.</td></tr>`;
    }

    render();
  </script>
</body>
</html>
