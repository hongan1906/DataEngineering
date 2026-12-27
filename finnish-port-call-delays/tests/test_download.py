import json
import threading
from datetime import date
from http.server import BaseHTTPRequestHandler, HTTPServer

import pytest

from ingest import download as d


@pytest.fixture
def api(monkeypatch):
    monkeypatch.setattr(d.time, "sleep", lambda s: None)
    state = {"hits": [], "errors": []}

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            state["hits"].append(self.path)
            code = state["errors"].pop() if state["errors"] else 200
            self.send_response(code)
            self.end_headers()
            self.wfile.write(json.dumps({"portCalls": []}).encode())

        def log_message(self, *args):
            pass

    server = HTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    state["url"] = f"http://127.0.0.1:{server.server_port}"
    yield state
    server.shutdown()


def test_one_file_per_day_and_no_second_download(api, tmp_path):
    args = (date(2025, 1, 30), date(2025, 2, 1), tmp_path, api["url"])
    assert d.download(*args) == 3
    before = len(api["hits"])
    assert d.download(*args) == 0
    assert len(api["hits"]) == before


def test_retries_server_errors(api):
    api["errors"] = [503, 429]
    assert d.fetch("port-calls", base=api["url"]) == {"portCalls": []}
    assert len(api["hits"]) == 3


def test_bad_request_is_not_retried(api):
    api["errors"] = [400]
    with pytest.raises(d.urllib.error.HTTPError):
        d.fetch("port-calls", base=api["url"])
    assert len(api["hits"]) == 1


def test_today_is_never_downloaded(api, tmp_path):
    today = d.datetime.now(d.timezone.utc).date()
    assert d.download(today, today, tmp_path, api["url"]) == 0
