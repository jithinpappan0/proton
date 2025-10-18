(function() {
  const boardEl = document.getElementById('board');
  const statusEl = document.getElementById('status');
  const resetBtn = document.getElementById('resetBtn');

  const WIN_LINES = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  let board = Array(9).fill(null);
  let current = 'X';
  let winner = null;

  function setStatus(message) {
    statusEl.textContent = message;
  }

  function getWinner() {
    for (const [a, b, c] of WIN_LINES) {
      if (board[a] && board[a] === board[b] && board[a] === board[c]) {
        return { player: board[a], line: [a, b, c] };
      }
    }
    return null;
  }

  function isFull() {
    return board.every(Boolean);
  }

  function render() {
    [...boardEl.children].forEach((cellEl, idx) => {
      cellEl.textContent = board[idx] || '';
      cellEl.classList.toggle('disabled', Boolean(board[idx] || winner));
      cellEl.classList.toggle('win', winner?.line.includes(idx));
    });

    if (winner) {
      setStatus(`Player ${winner.player} wins!`);
    } else if (isFull()) {
      setStatus('Draw!');
    } else {
      setStatus(`Player ${current}'s turn`);
    }
  }

  function handleCellClick(event) {
    const cell = event.currentTarget;
    const idx = Number(cell.getAttribute('data-index'));
    if (winner || board[idx]) return;

    board[idx] = current;
    winner = getWinner();
    if (!winner && !isFull()) current = current === 'X' ? 'O' : 'X';
    render();
  }

  function reset() {
    board = Array(9).fill(null);
    current = 'X';
    winner = null;
    render();
  }

  // Bind events
  [...boardEl.children].forEach(cell => cell.addEventListener('click', handleCellClick));
  resetBtn.addEventListener('click', reset);

  render();
})();
