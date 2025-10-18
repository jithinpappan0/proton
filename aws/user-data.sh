#!/bin/bash
set -euxo pipefail
export DEBIAN_FRONTEND=noninteractive

# Update and install nginx
apt-get update -y
apt-get install -y nginx

# Write app files
cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Tic-Tac-Toe</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600;800&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="/style.css" />
</head>
<body>
  <main class="container">
    <h1>Tic‑Tac‑Toe</h1>
    <div class="controls">
      <button id="resetBtn" class="btn">Reset</button>
      <div id="status" class="status">Player X's turn</div>
    </div>
    <div class="board" id="board" role="grid" aria-label="Tic Tac Toe Board">
      <button class="cell" data-index="0" aria-label="Cell 1" role="gridcell"></button>
      <button class="cell" data-index="1" aria-label="Cell 2" role="gridcell"></button>
      <button class="cell" data-index="2" aria-label="Cell 3" role="gridcell"></button>
      <button class="cell" data-index="3" aria-label="Cell 4" role="gridcell"></button>
      <button class="cell" data-index="4" aria-label="Cell 5" role="gridcell"></button>
      <button class="cell" data-index="5" aria-label="Cell 6" role="gridcell"></button>
      <button class="cell" data-index="6" aria-label="Cell 7" role="gridcell"></button>
      <button class="cell" data-index="7" aria-label="Cell 8" role="gridcell"></button>
      <button class="cell" data-index="8" aria-label="Cell 9" role="gridcell"></button>
    </div>
    <footer class="footer">
      <span>Two‑player local game. First to align three wins.</span>
    </footer>
  </main>
  <script src="/app.js"></script>
</body>
</html>
EOF

cat > /var/www/html/style.css <<'EOF'
* { box-sizing: border-box; }
:root { --bg:#0f172a; --panel:#111827; --muted:#94a3b8; --text:#e5e7eb; --accent:#22d3ee; --accent-2:#a78bfa; --win:#4ade80; --lose:#f87171; }
html, body { height: 100%; }
body { margin: 0; background: radial-gradient(1000px 800px at 80% 10%, rgba(34, 211, 238, 0.15), transparent 60%), radial-gradient(800px 600px at 10% 90%, rgba(167, 139, 250, 0.12), transparent 60%), var(--bg); color: var(--text); font-family: 'Inter', system-ui, -apple-system, Segoe UI, Roboto, Helvetica, Arial, "Apple Color Emoji", "Segoe UI Emoji"; }
.container { max-width: 720px; margin: 48px auto; padding: 24px; }
 h1 { text-align: center; font-weight: 800; letter-spacing: -0.02em; margin: 0 0 24px; }
.controls { display: flex; align-items: center; justify-content: space-between; gap: 12px; margin-bottom: 16px; }
.status { color: var(--muted); font-weight: 600; }
.btn { background: linear-gradient(135deg, var(--accent), var(--accent-2)); border: none; color: #00111a; font-weight: 800; padding: 10px 16px; border-radius: 10px; cursor: pointer; box-shadow: 0 10px 24px rgba(34, 211, 238, 0.25), 0 4px 10px rgba(167, 139, 250, 0.15); }
.btn:active { transform: translateY(1px); }
.board { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; width: min(480px, 90vw); margin: 24px auto; aspect-ratio: 1/1; }
.cell { background: linear-gradient(180deg, rgba(255,255,255,0.05), rgba(0,0,0,0.15)); border: 1px solid rgba(255,255,255,0.08); border-radius: 16px; font-size: clamp(40px, 12vw, 72px); font-weight: 800; color: #e2e8f0; cursor: pointer; display: flex; align-items: center; justify-content: center; user-select: none; transition: transform .05s ease-in-out, background .2s ease; }
.cell:hover { background: rgba(255,255,255,0.08); }
.cell.win { background: rgba(74, 222, 128, 0.2); border-color: rgba(74, 222, 128, 0.5); }
.cell.disabled { cursor: not-allowed; opacity: .6; }
.footer { text-align: center; color: var(--muted); margin-top: 16px; font-size: 14px; }
EOF

cat > /var/www/html/app.js <<'EOF'
(function() {
  const boardEl = document.getElementById('board');
  const statusEl = document.getElementById('status');
  const resetBtn = document.getElementById('resetBtn');

  const WIN_LINES = [ [0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6] ];
  let board = Array(9).fill(null);
  let current = 'X';
  let winner = null;

  function setStatus(message){ statusEl.textContent = message; }
  function getWinner(){ for (const [a,b,c] of WIN_LINES){ if(board[a] && board[a]===board[b] && board[a]===board[c]) return {player:board[a], line:[a,b,c]}; } return null; }
  function isFull(){ return board.every(Boolean); }
  function render(){
    [...boardEl.children].forEach((cellEl, idx)=>{
      cellEl.textContent = board[idx] || '';
      cellEl.classList.toggle('disabled', Boolean(board[idx] || winner));
      cellEl.classList.toggle('win', winner?.line.includes(idx));
    });
    if (winner) setStatus(`Player ${winner.player} wins!`);
    else if (isFull()) setStatus('Draw!');
    else setStatus(`Player ${current}'s turn`);
  }
  function handleCellClick(e){ const idx = Number(e.currentTarget.getAttribute('data-index')); if(winner||board[idx]) return; board[idx]=current; winner=getWinner(); if(!winner && !isFull()) current = current==='X' ? 'O' : 'X'; render(); }
  function reset(){ board=Array(9).fill(null); current='X'; winner=null; render(); }
  [...boardEl.children].forEach(cell=>cell.addEventListener('click', handleCellClick));
  resetBtn.addEventListener('click', reset);
  render();
})();
EOF

# Start and enable nginx
systemctl enable nginx
systemctl restart nginx

# Done
