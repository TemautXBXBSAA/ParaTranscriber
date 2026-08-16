import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'dart:io';

Future<bool> is_port_available(int port, [String? host]) async {
  host ??= '127.0.0.1';
  try {
    final serverSocket = await ServerSocket.bind(host, port);
    await serverSocket.close();
    return true;
  } on SocketException catch (_) {
    return false;
  }
}

class Connect {
  Map<String, String> headers = {"Content-Type": "application/json"};
  String URL;

  Connect(String URL)
    :URL = URL.startsWith("http") ? URL:"http://$URL";
  
  Future<http.Response> post(Map<String,String> body, {Map<String,String>? headers, String? path}) async {
    headers ??= this.headers;
    if (path != null){
      if (path.startsWith("/") != true){path = "/$path";}}
    else {path ??= "";}
    path = "$URL$path";
    return await http.post(Uri.parse(path), headers: headers, body: json.encode(body));
  }
  Future<http.Response> get({Map<String,String>? headers, String? path}) async {
    if (path != null){
      if (path.startsWith("/") != true){path = "/$path";}}
    else {path ??= "";}
    path = "$URL$path";
    if (headers != null){
      return await http.get(Uri.parse(path), headers: headers);
    } else {
      return await http.get(Uri.parse(path));
    }
  }
}

class _PYcode {
  String file_name = "Test_Server.py";
  String get file_path => "${Directory.current.path}/$file_name";
  Process? process;

  _PYcode([String? file_name,String? file_path])
    : this.file_name = file_name ?? "Test_Server.py";
  
  Future<void> gen_pycode(int port) async {
    String pycode = """import socket
import json
import hashlib
import threading
from urllib.parse import urlparse, parse_qs
class SimpleHTTPServer:
    def __init__(self, host='127.0.0.1', port=$port):
        self.host = host
        self.port = port
        self.server_socket = None
    def start(self):
        self.server_socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.server_socket.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.server_socket.bind((self.host, self.port))
        self.server_socket.listen(5)
        
        print(f"Server start on http://{self.host}:{self.port}")
        
        try:
            while True:
                client_socket, client_address = self.server_socket.accept()
                print(f"Connect from: {client_address}")
                thread = threading.Thread(target=self.handle_client, args=(client_socket,))
                thread.daemon = True
                thread.start()
        except KeyboardInterrupt:
            pass
        finally:
            self.server_socket.close()
    
    def handle_client(self, client_socket):
        try:
            request_data = b""
            while True:
                chunk = client_socket.recv(4096)
                if not chunk:
                    break
                request_data += chunk
                if b"\\r\\n\\r\\n" in request_data:
                    header_part = request_data.split(b"\\r\\n\\r\\n")[0].decode('utf-8', errors='ignore')
                    if 'Content-Length' in header_part:
                        content_length = int(header_part.split('Content-Length:')[1].split('\\r\\n')[0].strip())
                        body_received = len(request_data.split(b"\\r\\n\\r\\n", 1)[1]) if b"\\r\\n\\r\\n" in request_data else 0
                        if body_received >= content_length:
                            break
                    else:
                        break
            
            if not request_data:
                client_socket.close()
                return
            request_text = request_data.decode('utf-8', errors='ignore')
            method, path, headers, body = self.parse_request(request_text)
            response = self.route_request(method, path, headers, body)
            client_socket.sendall(response.encode('utf-8'))
            
        except Exception as e:
            print(f"Erro: {e}")
            error_response = self.create_response(500, {"error": "Internal Server Error"})
            try:
                client_socket.sendall(error_response.encode('utf-8'))
            except:
                pass
        finally:
            client_socket.close()
    
    def parse_request(self, request_text):
        lines = request_text.split('\\r\\n')
        request_line = lines[0]
        parts = request_line.split(' ')
        method = parts[0]
        path = parts[1] if len(parts) > 1 else '/'
        headers = {}
        i = 1
        while i < len(lines) and lines[i]:
            if ':' in lines[i]:
                key, value = lines[i].split(':', 1)
                headers[key.strip()] = value.strip()
            i += 1
        body = ""
        if '\\r\\n\\r\\n' in request_text:
            body = request_text.split('\\r\\n\\r\\n', 1)[1]
        
        return method, path, headers, body
    
    def route_request(self, method, path, headers, body):
        parsed_url = urlparse(path)
        query_params = parse_qs(parsed_url.query)
        clean_path = parsed_url.path
        if method == 'GET' and clean_path == '/':
            return self.index()
        elif clean_path == "/test":
            if method == 'POST':
                return self.test_post(headers, body)
            elif method == 'GET':
                return self.test_get()
            else:
                return self.create_response(405, {"error": "Method Not Allowed"})
    
    def index(self):
        html = "<h1>Python server run successfully.</h1>"
        return self.create_response(200, html, content_type='text/html')
    
    def test_post(self, headers, body):
        try:
            req = json.loads(body) if body else {}
            json_str = json.dumps(req, sort_keys=True, separators=(',', ':'))
            md5_hash = hashlib.md5(json_str.encode('utf-8')).hexdigest()
            print(headers, req)
            response_data = {"md5": md5_hash}
            return self.create_response(200, response_data)
        except json.JSONDecodeError:
            return self.create_response(400, {"error": "Invalid JSON"})
        except Exception as e:
            return self.create_response(500, {"error": str(e)})
    
    def test_get(self):
        response_data = {"version": "0.0.1"}
        return self.create_response(200, response_data)
    
    def create_response(self, status_code, body, content_type='application/json'):
        status_messages = {
            200: "OK",
            400: "Bad Request",
            404: "Not Found",
            500: "Internal Server Error"
        }
        
        status_message = status_messages.get(status_code, "Unknown")
        if isinstance(body, dict):
            body_str = json.dumps(body)
        else:
            body_str = body
        body_bytes = body_str.encode('utf-8')
        response = f"HTTP/1.1 {status_code} {status_message}\\r\\n"
        response += f"Content-Type: {content_type}; charset=utf-8\\r\\n" 
        response += f"Content-Length: {len(body_bytes)}\\r\\n"
        response += "Connection: close\\r\\n"
        response += "\\r\\n"
        return response + body_str


if __name__ == '__main__':
    server = SimpleHTTPServer()
    server.start()
""";
    File(file_path).writeAsStringSync(pycode,mode: FileMode.writeOnly);
  }
  Future<void> run_process() async {
    try{
      process = await Process.start("python", [file_path]);
      print('Python server process started with PID: ${process?.pid}');
    } catch (e) {
      print("Failed to run python code: $e ");
    }
  }
  void stop_process() {
    if (process != null) {
      process!.kill();
      print('Python server process stopped.');
    }
  }
}

void main() async {
  // Only for Test
  bool gen_port_success = false;
  int? port;
  for (var i = 0; i < 10; i++){
    port = 1000 + Random().nextInt(8999);
    if (await is_port_available(port)){
      gen_port_success = true;
      break;}
  }
  if (!gen_port_success){
    print("Failed to generate available port");
    return;
  }
  _PYcode pycode = _PYcode();
  await pycode.gen_pycode(port!);
  await pycode.run_process();

  try{
  Connect server = Connect("127.0.0.1:$port");
  http.Response resp =  await server.get();
  print(resp.body);

  resp =  await server.get(path: "test");
  print(resp.body);

  Map<String,String> body = {"text": "Hello World"};
  resp = await server.post(body,path: "test");
  print(resp.body);
  }
  catch(e){
    print(e);
  }
  finally{
    pycode.stop_process();
    print("Finished");
  }
}
