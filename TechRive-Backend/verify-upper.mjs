0import 'dotenv/config';
const BASE = 'http://localhost:4000/api/v1';

// Correct uppercase-email test (proper domain techrive.com)
{
  const res = await fetch(`${BASE}/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: 'TEACHER@TECHIVE.COM'.replace('TECHIVE', 'TECHRIVE'), password: 'teacher123' }),
  });
  console.log(`LOGIN TEACHER@TECHIVE.COM (upper) => ${res.status} (expect 200)`);
}
