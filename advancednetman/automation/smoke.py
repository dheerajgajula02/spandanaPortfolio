"""Verify real responses, security headers, assets, and deployed revision."""
import argparse
import json
from pathlib import Path
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

HEADERS = {'User-Agent': 'Spandana-Deployment-Check/1.0', 'Cache-Control': 'no-cache'}

def check(base, revision=None):
    paths = [('/healthz', b'ok'), ('/', b'Spandana'), ('/styles.css', b'--paper'),
             ('/script.js', b'aria-expanded'), ('/assets/favicon.svg', b'<svg'),
             ('/assets/spandana-resume.pdf', b'%PDF-')]
    if revision:
        paths.append(('/version.json', revision.encode()))
    for path, expected in paths:
        request = Request(base.rstrip('/') + path, headers=HEADERS)
        try:
            response = urlopen(request, timeout=12)
        except HTTPError as error:
            raise ValueError(f'{path} returned HTTP {error.code}') from error
        with response:
            data = response.read()
            if response.status != 200 or expected not in data:
                raise ValueError(f'Unexpected response for {path}')
            if path == '/' and not response.headers.get('Content-Security-Policy'):
                raise ValueError('Missing Content-Security-Policy')
    for path, allowed in [('/.git/config', (403, 404)), ('/missing-file.js', (404,))]:
        try:
            with urlopen(Request(base.rstrip('/') + path, headers=HEADERS), timeout=12) as response:
                raise ValueError(f'Unexpected public response for {path}: {response.status}')
        except HTTPError as error:
            if error.code not in allowed:
                raise


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('url')
    parser.add_argument('--revision')
    parser.add_argument('--attempts', type=int, default=8)
    parser.add_argument('--report')
    args = parser.parse_args()
    for attempt in range(args.attempts):
        try:
            check(args.url, args.revision)
            print(f'PASS: {args.url} — page, health, assets, resume, security, and revision')
            if args.report:
                Path(args.report).write_text(json.dumps({
                    'url': args.url, 'revision': args.revision, 'status': 'healthy',
                    'checked_at': time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()),
                }, indent=2) + '\n')
            return 0
        except (HTTPError, URLError, TimeoutError, ValueError, OSError) as error:
            print(f'Attempt {attempt + 1}: {error}', file=sys.stderr)
            if attempt + 1 < args.attempts:
                time.sleep(2)
    return 1


if __name__ == '__main__':
    sys.exit(main())
