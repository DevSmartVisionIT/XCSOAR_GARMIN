"""Prints what the iPhone test script sends. Stop with Ctrl+C."""
import datetime
import socket
from http.server import BaseHTTPRequestHandler, HTTPServer


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        print(datetime.datetime.now().strftime('%H:%M:%S'), 'CHEGOU do', self.client_address[0],
              self.path[:200], flush=True)
        self.send_response(200)
        self.send_header('Content-Length', '2')
        self.end_headers()
        self.wfile.write(b'ok')

    def log_message(self, *args):
        pass


print('Esperando o iPhone na porta 8753. Ctrl+C para parar.', flush=True)
HTTPServer(('0.0.0.0', 8753), Handler).serve_forever()
