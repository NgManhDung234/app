import os
import tempfile
import unittest
from unittest.mock import patch

tmp = tempfile.TemporaryDirectory()
os.environ['QUIZMASTER_DB'] = os.path.join(tmp.name, 'test.sqlite3')
from fastapi.testclient import TestClient
import server

class OnlineFlowTest(unittest.TestCase):
    def test_permissions_exam_and_ai_lock(self):
        c = TestClient(server.app)
        server.create_user('teacher', 'password123', 'teacher')
        self.assertEqual(c.post('/register', json={'username':'student', 'password':'password123'}).status_code, 200)
        def login(name):
            return {'Authorization':'Bearer '+c.post('/login', json={'username':name,'password':'password123'}).json()['token']}
        teacher, student = login('teacher'), login('student')
        import time
        now = int(time.time())
        room = {'title':'Test', 'opens':now-1, 'closes':now+600, 'duration_minutes':5, 'questions':[{'text':'Q','options':['A','B'], 'correct_index':1}]}
        self.assertEqual(c.post('/rooms', headers=student, json=room).status_code, 403)
        code = c.post('/rooms', headers=teacher, json=room).json()['code']
        joined = c.post(f'/rooms/{code}/join', headers=student).json()
        self.assertNotIn('correct_index', joined['questions'][0])
        self.assertEqual(c.post('/ai', headers=student, json={'question':'help'}).status_code, 403)
        self.assertEqual(c.get(f'/rooms/{code}/results', headers=student).status_code, 404)
        url = f"/attempts/{joined['attempt_id']}/submit"
        self.assertEqual(c.post(url, headers=student, json={'answers':{'0':1}}).json(), {'submitted':True})
        self.assertEqual(c.post(url, headers=student, json={'answers':{'0':0}}).json(), {'submitted':True})
        self.assertEqual(c.get(f'/rooms/{code}/results', headers=teacher).json()[0]['score'], 10)
        self.assertEqual(c.post(f'/rooms/{code}/join', headers=student).status_code, 409)

    def test_saved_answers_resume_and_time_expiry(self):
        c = TestClient(server.app)
        server.create_user('lecturer', 'password123', 'teacher')
        server.create_user('learner', 'password123')
        def login(name):
            return {'Authorization':'Bearer '+c.post('/login', json={'username':name,'password':'password123'}).json()['token']}
        teacher, student = login('lecturer'), login('learner')
        now = int(__import__('time').time())
        room = {'title':'Expiry', 'opens':now-1, 'closes':now+600, 'duration_minutes':1, 'questions':[{'text':'Q','options':['A','B'], 'correct_index':1}]}
        code = c.post('/rooms', headers=teacher, json=room).json()['code']
        attempt = c.post(f'/rooms/{code}/join', headers=student).json()
        self.assertEqual(c.post(f"/attempts/{attempt['attempt_id']}/save", headers=student, json={'answers':{'0':1}}).status_code, 200)
        self.assertEqual(c.post(f'/rooms/{code}/join', headers=student).json()['answers'], {'0':1})
        with patch.object(server.time, 'time', return_value=now+61):
            result = c.get(f'/rooms/{code}/results', headers=teacher).json()
            self.assertEqual(result[0]['score'], 10)
            self.assertEqual(c.post(f"/attempts/{attempt['attempt_id']}/save", headers=student, json={'answers':{'0':0}}).status_code, 409)

    def test_ai_proxy_uses_context(self):
        c = TestClient(server.app)
        server.create_user('ai_student', 'password123')
        token = c.post('/login', json={'username':'ai_student','password':'password123'}).json()['token']
        class Response:
            def raise_for_status(self): pass
            def json(self): return {'candidates':[{'content':{'parts':[{'text':'Lời giải thử'}]}}]}
        async def fake_post(client, url, **kwargs):
            self.assertIn('ngữ cảnh mẫu', kwargs['json']['contents'][0]['parts'][0]['text'])
            return Response()
        with patch.dict(os.environ, {'GEMINI_API_KEY':'test'}), patch.object(server.httpx.AsyncClient, 'post', fake_post):
            response = c.post('/ai', headers={'Authorization':'Bearer '+token}, json={'question':'Giải thích', 'context':'ngữ cảnh mẫu'})
        self.assertEqual(response.json(), {'answer':'Lời giải thử'})

if __name__ == '__main__': unittest.main()
