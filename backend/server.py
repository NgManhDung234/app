"""QuizMaster online service. Run with uvicorn server:app from this directory."""
import hashlib
import hmac
import json
import os
import secrets
import sqlite3
import time
from contextlib import contextmanager

import httpx
from fastapi import FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

DB = os.environ.get('QUIZMASTER_DB', 'quizmaster.sqlite3')
app = FastAPI(title='QuizMaster API')
app.add_middleware(CORSMiddleware, allow_origin_regex=r'http://(localhost|127\.0\.0\.1)(:\d+)?', allow_methods=['GET', 'POST'], allow_headers=['Authorization', 'Content-Type'])

@contextmanager
def db():
    conn = sqlite3.connect(DB, timeout=10)
    conn.row_factory = sqlite3.Row
    conn.execute('PRAGMA foreign_keys=ON')
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()

def initialize():
    with db() as c:
        c.executescript('''
        CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY, username TEXT UNIQUE NOT NULL, salt TEXT NOT NULL, password TEXT NOT NULL, role TEXT NOT NULL);
        CREATE TABLE IF NOT EXISTS sessions(token_hash TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id), expires INTEGER NOT NULL);
        CREATE TABLE IF NOT EXISTS rooms(id INTEGER PRIMARY KEY, code TEXT UNIQUE NOT NULL, owner INTEGER NOT NULL REFERENCES users(id), title TEXT NOT NULL, questions TEXT NOT NULL, opens INTEGER NOT NULL, closes INTEGER NOT NULL, duration INTEGER NOT NULL, closed INTEGER NOT NULL DEFAULT 0);
        CREATE TABLE IF NOT EXISTS attempts(id INTEGER PRIMARY KEY, room_id INTEGER NOT NULL REFERENCES rooms(id), student_id INTEGER NOT NULL REFERENCES users(id), started INTEGER NOT NULL, deadline INTEGER NOT NULL, answers TEXT, score REAL, submitted INTEGER, UNIQUE(room_id,student_id));
        ''')

initialize()

def password_hash(password, salt):
    return hashlib.pbkdf2_hmac('sha256', password.encode(), bytes.fromhex(salt), 310000).hex()

def create_user(username, password, role='student'):
    username = username.strip().lower()
    if not 3 <= len(username) <= 80 or not 8 <= len(password) <= 128 or role not in ('student', 'teacher'):
        raise ValueError('Tên đăng nhập 3–80 ký tự, mật khẩu 8–128 ký tự')
    salt = secrets.token_hex(16)
    with db() as c:
        c.execute('INSERT INTO users(username,salt,password,role) VALUES(?,?,?,?)', (username, salt, password_hash(password, salt), role))

def auth(authorization):
    if not authorization or not authorization.startswith('Bearer '):
        raise HTTPException(401, 'Cần đăng nhập')
    token = hashlib.sha256(authorization[7:].encode()).hexdigest()
    with db() as c:
        user = c.execute('SELECT u.id,u.username,u.role FROM users u JOIN sessions s ON s.user_id=u.id WHERE s.token_hash=? AND s.expires>?', (token, int(time.time()))).fetchone()
    if not user:
        raise HTTPException(401, 'Phiên đăng nhập hết hạn')
    return dict(user)

class Credentials(BaseModel):
    username: str = Field(min_length=3, max_length=80)
    password: str = Field(min_length=8, max_length=128)

@app.post('/register')
def register(data: Credentials):
    try:
        create_user(data.username, data.password)
    except (ValueError, sqlite3.IntegrityError):
        raise HTTPException(400, 'Tên đăng nhập không hợp lệ hoặc đã tồn tại')
    return {'message': 'Đã tạo tài khoản học sinh'}

@app.post('/login')
def login(data: Credentials):
    with db() as c:
        user = c.execute('SELECT * FROM users WHERE username=?', (data.username.strip().lower(),)).fetchone()
        if not user or not hmac.compare_digest(user['password'], password_hash(data.password, user['salt'])):
            raise HTTPException(401, 'Sai tên đăng nhập hoặc mật khẩu')
        token = secrets.token_urlsafe(32)
        c.execute('INSERT INTO sessions VALUES(?,?,?)', (hashlib.sha256(token.encode()).hexdigest(), user['id'], int(time.time()) + 86400))
    return {'token': token, 'role': user['role'], 'username': user['username']}

class Question(BaseModel):
    text: str = Field(min_length=1, max_length=4000)
    options: list[str] = Field(min_length=2, max_length=6)
    correct_index: int

class RoomInput(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    questions: list[Question] = Field(min_length=1, max_length=100)
    opens: int
    closes: int
    duration_minutes: int = Field(ge=1, le=240)

@app.post('/rooms')
def create_room(data: RoomInput, authorization: str | None = Header(default=None)):
    user = auth(authorization)
    if user['role'] != 'teacher': raise HTTPException(403, 'Chỉ giảng viên được tạo phòng')
    if data.opens >= data.closes or data.closes <= time.time(): raise HTTPException(400, 'Thời gian phòng không hợp lệ')
    if any(q.correct_index < 0 or q.correct_index >= len(q.options) or any(not x.strip() for x in q.options) for q in data.questions):
        raise HTTPException(400, 'Phương án hoặc đáp án không hợp lệ')
    code = secrets.token_urlsafe(12)
    with db() as c:
        c.execute('INSERT INTO rooms(code,owner,title,questions,opens,closes,duration) VALUES(?,?,?,?,?,?,?)', (code, user['id'], data.title, json.dumps([q.model_dump() for q in data.questions], ensure_ascii=False), data.opens, data.closes, data.duration_minutes * 60))
    return {'code': code, 'duration': data.duration_minutes}

def finish_attempt(c, row, answers, now):
    questions = json.loads(row['questions'])
    correct = sum(answers.get(str(i)) == q['correct_index'] for i, q in enumerate(questions))
    c.execute('UPDATE attempts SET answers=?,score=?,submitted=? WHERE id=? AND submitted IS NULL', (json.dumps(answers), 10 * correct / len(questions), now, row['id']))

def finish_expired(c, room_id, now):
    rows = c.execute('SELECT a.*,r.questions FROM attempts a JOIN rooms r ON r.id=a.room_id WHERE a.room_id=? AND a.submitted IS NULL AND a.deadline<=?', (room_id, now)).fetchall()
    for row in rows:
        finish_attempt(c, row, json.loads(row['answers'] or '{}'), row['deadline'])

@app.get('/rooms')
def list_rooms(authorization: str | None = Header(default=None)):
    user = auth(authorization)
    if user['role'] != 'teacher': raise HTTPException(403)
    with db() as c:
        return [dict(row) for row in c.execute('SELECT code,title,opens,closes,closed FROM rooms WHERE owner=? ORDER BY id DESC', (user['id'],))]

@app.post('/rooms/{code}/close')
def close_room(code: str, authorization: str | None = Header(default=None)):
    user = auth(authorization)
    with db() as c:
        room = c.execute('SELECT id FROM rooms WHERE code=? AND owner=?', (code, user['id'])).fetchone()
        if not room: raise HTTPException(404, 'Không tìm thấy phòng')
        now = int(time.time())
        rows = c.execute('SELECT a.*,r.questions FROM attempts a JOIN rooms r ON r.id=a.room_id WHERE a.room_id=? AND a.submitted IS NULL', (room['id'],)).fetchall()
        for row in rows:
            finish_attempt(c, row, json.loads(row['answers'] or '{}'), min(now, row['deadline']))
        cur = c.execute('UPDATE rooms SET closed=1 WHERE code=? AND owner=?', (code, user['id']))
        if not cur.rowcount: raise HTTPException(404, 'Không tìm thấy phòng')
    return {'closed': True}

@app.post('/rooms/{code}/join')
def join(code: str, authorization: str | None = Header(default=None)):
    user = auth(authorization)
    if user['role'] != 'student': raise HTTPException(403, 'Chỉ học sinh được tham gia')
    now = int(time.time())
    with db() as c:
        room = c.execute('SELECT * FROM rooms WHERE code=?', (code,)).fetchone()
        if not room or room['closed'] or not room['opens'] <= now < room['closes']: raise HTTPException(404, 'Phòng không tồn tại hoặc đã đóng')
        finish_expired(c, room['id'], now)
        c.execute('INSERT OR IGNORE INTO attempts(room_id,student_id,started,deadline) VALUES(?,?,?,?)', (room['id'], user['id'], now, min(now + room['duration'], room['closes'])))
        attempt = c.execute('SELECT * FROM attempts WHERE room_id=? AND student_id=?', (room['id'], user['id'])).fetchone()
        if attempt['submitted'] is not None or now >= attempt['deadline']: raise HTTPException(409, 'Lượt thi đã nộp hoặc hết hạn')
        questions = [{'text': q['text'], 'options': q['options']} for q in json.loads(room['questions'])]
    return {'attempt_id': attempt['id'], 'title': room['title'], 'deadline': attempt['deadline'], 'server_time': now, 'questions': questions, 'answers': json.loads(attempt['answers'] or '{}')}

class Submission(BaseModel):
    answers: dict[str, int]

def validate_answers(questions, answers):
    for key, value in answers.items():
        if not key.isdecimal() or str(int(key)) != key or int(key) >= len(questions) or value < 0 or value >= len(questions[int(key)]['options']):
            raise HTTPException(400, 'Đáp án không hợp lệ')

@app.post('/attempts/{attempt_id}/save')
def save_answers(attempt_id: int, data: Submission, authorization: str | None = Header(default=None)):
    user = auth(authorization)
    now = int(time.time())
    with db() as c:
        c.execute('BEGIN IMMEDIATE')
        row = c.execute('SELECT a.*,r.questions,r.closed FROM attempts a JOIN rooms r ON r.id=a.room_id WHERE a.id=? AND a.student_id=?', (attempt_id, user['id'])).fetchone()
        if not row: raise HTTPException(404, 'Không tìm thấy lượt thi')
        if row['submitted'] is not None or row['closed'] or now >= row['deadline']: raise HTTPException(409, 'Bài thi đã kết thúc')
        validate_answers(json.loads(row['questions']), data.answers)
        c.execute('UPDATE attempts SET answers=? WHERE id=?', (json.dumps(data.answers), attempt_id))
    return {'saved': True}

@app.post('/attempts/{attempt_id}/submit')
def submit(attempt_id: int, data: Submission, authorization: str | None = Header(default=None)):
    user = auth(authorization)
    now = int(time.time())
    with db() as c:
        c.execute('BEGIN IMMEDIATE')
        row = c.execute('SELECT a.*,r.questions,r.closed FROM attempts a JOIN rooms r ON r.id=a.room_id WHERE a.id=? AND a.student_id=?', (attempt_id, user['id'])).fetchone()
        if not row: raise HTTPException(404, 'Không tìm thấy lượt thi')
        if row['submitted'] is not None: return {'submitted': True}
        if now >= row['deadline'] or row['closed']: raise HTTPException(409, 'Đã hết thời gian nộp bài')
        questions = json.loads(row['questions'])
        validate_answers(questions, data.answers)
        finish_attempt(c, row, data.answers, now)
    return {'submitted': True}

@app.get('/rooms/{code}/results')
def results(code: str, authorization: str | None = Header(default=None)):
    user = auth(authorization)
    with db() as c:
        room = c.execute('SELECT id FROM rooms WHERE code=? AND owner=?', (code, user['id'])).fetchone()
        if not room: raise HTTPException(404, 'Không tìm thấy phòng')
        finish_expired(c, room['id'], int(time.time()))
        return [dict(x) for x in c.execute('SELECT u.username,a.score,a.submitted FROM attempts a JOIN users u ON u.id=a.student_id WHERE a.room_id=?', (room['id'],))]

class AiInput(BaseModel):
    question: str = Field(min_length=1, max_length=2000)
    context: str = Field(default='', max_length=5000)

@app.post('/ai')
async def ai(data: AiInput, authorization: str | None = Header(default=None)):
    user = auth(authorization)
    with db() as c:
        active = c.execute('SELECT 1 FROM attempts a JOIN rooms r ON r.id=a.room_id WHERE a.student_id=? AND a.submitted IS NULL AND a.deadline>? AND r.closed=0', (user['id'], int(time.time()))).fetchone()
    if active: raise HTTPException(403, 'Không thể sử dụng AI trong khi đang thi')
    key = os.environ.get('GEMINI_API_KEY')
    if not key: raise HTTPException(503, 'Máy chủ chưa cấu hình trợ lý AI')
    async with httpx.AsyncClient(timeout=30) as client:
        try:
            model = os.environ.get('GEMINI_MODEL', 'gemini-3.5-flash-lite')
            if not model.replace('-', '').replace('.', '').isalnum(): raise HTTPException(503, 'Tên mô hình không hợp lệ')
            response = await client.post(f'https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent', headers={'x-goog-api-key': key}, json={'contents':[{'parts':[{'text':'Bạn là trợ giảng Flutter và Dart. Giải thích dễ hiểu, thừa nhận khi không chắc chắn. Bối cảnh ôn tập: '+data.context+'\nCâu hỏi: '+data.question}]}]})
            response.raise_for_status()
            return {'answer': response.json()['candidates'][0]['content']['parts'][0]['text']}
        except (httpx.HTTPError, KeyError, IndexError):
            raise HTTPException(502, 'Không thể nhận câu trả lời AI, vui lòng thử lại')

if __name__ == '__main__':
    import getpass
    username = input('Tên giảng viên: ')
    password = getpass.getpass('Mật khẩu (tối thiểu 8 ký tự): ')
    create_user(username, password, 'teacher')
    print('Đã tạo tài khoản giảng viên')
