#!/usr/bin/env python3
"""
shutdown_server.py
Client script for remotely shutting down the Flask server.
"""
import sys
import requests

# Server configuration constants
SERVER_HOST = "127.0.0.1"
SERVER_PORT = 8029
REQUEST_TIMEOUT = 5.0


def shutdown_server(host: str, port: int, timeout: float = 5.0) -> bool:
    url = f"http://{host}:{port}/api/shutdown"
    
    try:
        print(f"Sending shutdown request to {url} ...")
        response = requests.post(url, timeout=timeout)
        
        if response.status_code == 200:
            data = response.json()
            print(f"Shutdown request accepted: {data.get('message', 'OK')}")
            return True
        else:
            print(f"Server returned error status code: {response.status_code}")
            print(f"Response content: {response.text}")
            return False
            
    except requests.exceptions.ConnectionError:
        print(f"Failed to connect to server {host}:{port}")
        print("Please verify that the server is running and the address/port are correct.")
        return False
        
    except requests.exceptions.Timeout:
        print(f"Request timed out ({timeout}s), but the server may be in the process of shutting down.")
        # Timeout may occur because the server started shutting down before responding
        return True
        
    except Exception as e:
        print(f"Error: {type(e).__name__}: {e}")
        return False

if __name__ == "__main__":
    success = shutdown_server(SERVER_HOST, SERVER_PORT, REQUEST_TIMEOUT)
    sys.exit(0 if success else 1)
