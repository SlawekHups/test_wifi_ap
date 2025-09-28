#!/usr/bin/env python3
"""
Serwer HTTP z API do wykonywania skryptów
Rozszerza podstawowy serwer Python o możliwość wykonywania skryptów z dashboard
"""

import http.server
import socketserver
import json
import subprocess
import os
import sys
import threading
import time
from urllib.parse import urlparse, parse_qs

class ScriptExecutionHandler(http.server.BaseHTTPRequestHandler):
    """Handler dla wykonywania skryptów i serwowania plików"""
    
    def do_GET(self):
        """Obsługa GET requestów - serwowanie plików statycznych"""
        # Obsłuż główny plik dashboard.html
        if self.path == '/' or self.path == '/dashboard.html':
            self.serve_file('dashboard.html')
        elif self.path.startswith('/'):
            # Obsłuż inne pliki
            file_path = self.path[1:]  # Usuń pierwszy slash
            self.serve_file(file_path)
        else:
            self.send_error(404, "File not found")
    
    def do_POST(self):
        """Obsługa POST requestów"""
        if self.path == '/execute_script':
            self.handle_script_execution()
        else:
            self.send_error(404, "Endpoint not found")
    
    def serve_file(self, file_path):
        """Serwuj plik statyczny lub listuj katalog"""
        try:
            # Sprawdź czy plik/katalog istnieje
            if not os.path.exists(file_path):
                self.send_error(404, "File not found")
                return
            
            # Jeśli to katalog, zwróć listę plików
            if os.path.isdir(file_path):
                self.serve_directory(file_path)
                return
            
            # Określ typ MIME
            if file_path.endswith('.html'):
                content_type = 'text/html'
            elif file_path.endswith('.css'):
                content_type = 'text/css'
            elif file_path.endswith('.js'):
                content_type = 'application/javascript'
            elif file_path.endswith('.json'):
                content_type = 'application/json'
            elif file_path.endswith('.csv'):
                content_type = 'text/csv'
            else:
                content_type = 'text/plain'
            
            # Wyślij plik
            with open(file_path, 'rb') as f:
                content = f.read()
            
            self.send_response(200)
            self.send_header('Content-type', content_type)
            self.send_header('Content-Length', str(len(content)))
            self.send_header('Access-Control-Allow-Origin', '*')
            self.end_headers()
            self.wfile.write(content)
            
        except Exception as e:
            print(f"Error serving file {file_path}: {e}")
            self.send_error(500, f"Error serving file: {str(e)}")
    
    def serve_directory(self, dir_path):
        """Listuj zawartość katalogu"""
        try:
            # Pobierz listę plików
            files = []
            for filename in os.listdir(dir_path):
                file_path = os.path.join(dir_path, filename)
                if os.path.isfile(file_path):
                    stat = os.stat(file_path)
                    files.append({
                        'name': filename,
                        'size': stat.st_size,
                        'modified': stat.st_mtime
                    })
            
            # Sortuj po dacie modyfikacji (najnowsze pierwsze)
            files.sort(key=lambda x: x['modified'], reverse=True)
            
            # Zwróć jako JSON
            import json
            content = json.dumps(files, indent=2)
            
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.send_header('Content-Length', str(len(content)))
            self.send_header('Access-Control-Allow-Origin', '*')
            self.end_headers()
            self.wfile.write(content.encode('utf-8'))
            
        except Exception as e:
            print(f"Error serving directory {dir_path}: {e}")
            self.send_error(500, f"Error serving directory: {str(e)}")
    
    def handle_script_execution(self):
        """Wykonaj skrypt i zwróć wynik"""
        try:
            # Pobierz dane JSON
            content_length = int(self.headers['Content-Length'])
            post_data = self.rfile.read(content_length)
            data = json.loads(post_data.decode('utf-8'))
            
            command = data.get('command', '')
            script_type = data.get('type', 'script')
            
            print(f"Executing command: {command}")
            
            # Wykonaj skrypt
            if script_type == 'script':
                result = self.execute_script(command)
            else:
                result = {"success": False, "error": "Unknown script type"}
            
            # Wyślij odpowiedź JSON
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.send_header('Access-Control-Allow-Origin', '*')
            self.send_header('Access-Control-Allow-Methods', 'POST, GET, OPTIONS')
            self.send_header('Access-Control-Allow-Headers', 'Content-Type')
            self.end_headers()
            
            self.wfile.write(json.dumps(result).encode('utf-8'))
            
        except Exception as e:
            print(f"Error executing script: {e}")
            self.send_error(500, f"Script execution error: {str(e)}")
    
    def execute_script(self, command):
        """Wykonaj skrypt bash"""
        try:
            # Zmień na katalog projektu
            os.chdir('/Users/slawek/test_wifi_ap')
            
            # Wykonaj komendę
            if command.startswith('./') or command.startswith('bash '):
                # To jest skrypt - nadaj uprawnienia i wykonaj
                if command.startswith('./'):
                    script_path = command.split()[0][2:]  # Pobierz tylko nazwę skryptu bez argumentów
                else:  # bash command
                    script_path = command.split()[1]  # Pobierz nazwę skryptu po "bash"
                
                if os.path.exists(script_path):
                    os.chmod(script_path, 0o755)
                
                # Wykonaj skrypt w tle
                # Podziel komendę na argumenty
                import shlex
                cmd_args = shlex.split(command)
                process = subprocess.Popen(
                    cmd_args,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                    text=True,
                    cwd='/Users/slawek/test_wifi_ap'
                )
                
                # Czekaj na zakończenie z timeout
                try:
                    stdout, stderr = process.communicate(timeout=120)  # 2 minuty timeout
                    
                    if process.returncode == 0:
                        return {
                            "success": True,
                            "output": stdout,
                            "error": stderr
                        }
                    else:
                        return {
                            "success": False,
                            "error": stderr or stdout or "Script failed",
                            "output": stdout
                        }
                        
                except subprocess.TimeoutExpired:
                    process.kill()
                    return {
                        "success": False,
                        "error": "Script timeout (120 seconds)"
                    }
                    
            else:
                # To jest komenda systemowa
                process = subprocess.Popen(
                    command,
                    shell=True,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                    text=True
                )
                
                stdout, stderr = process.communicate(timeout=60)
                
                if process.returncode == 0:
                    return {
                        "success": True,
                        "output": stdout,
                        "error": stderr
                    }
                else:
                    return {
                        "success": False,
                        "error": stderr or stdout or "Command failed",
                        "output": stdout
                    }
                    
        except Exception as e:
            return {
                "success": False,
                "error": f"Execution error: {str(e)}"
            }
    
    def do_OPTIONS(self):
        """Obsługa CORS preflight"""
        self.send_response(200)
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'POST, GET, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.end_headers()
    
    def log_message(self, format, *args):
        """Wyłącz logowanie HTTP"""
        pass

def main():
    """Uruchom serwer z API"""
    import sys
    
    # Sprawdź czy port został przekazany jako argument
    if len(sys.argv) > 1:
        try:
            PORT = int(sys.argv[1])
        except ValueError:
            PORT = 8000
    else:
        PORT = 8000
    
    print(f"🚀 Starting server with API on port {PORT}")
    print(f"📁 Serving directory: /Users/slawek/test_wifi_ap")
    print(f"🌐 Dashboard: http://localhost:{PORT}/dashboard.html")
    print(f"⚡ API endpoint: http://localhost:{PORT}/execute_script")
    print()
    print("Press Ctrl+C to stop server")
    print("=" * 60)
    
    # Zmień na katalog projektu
    os.chdir('/Users/slawek/test_wifi_ap')
    
    # Uruchom serwer
    with socketserver.TCPServer(("", PORT), ScriptExecutionHandler) as httpd:
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\n🛑 Server stopped by user")
            sys.exit(0)

if __name__ == "__main__":
    main()
