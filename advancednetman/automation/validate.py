"""Dependency-free content checks before a deployment touches the live site."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urlsplit
import sys

ROOT = Path(__file__).resolve().parents[2]


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids = set()
        self.links = []
        self.headings = 0
        self.errors = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if 'id' in attrs:
            if attrs['id'] in self.ids:
                self.errors.append(f'Duplicate id: {attrs["id"]}')
            self.ids.add(attrs['id'])
        if tag == 'h1':
            self.headings += 1
        for name in ('href', 'src'):
            if name in attrs:
                self.links.append(attrs[name])
        if tag == 'a' and attrs.get('target') == '_blank':
            if 'noopener' not in attrs.get('rel', ''):
                self.errors.append('External tab link lacks noopener')


def main():
    page = Page()
    page.feed((ROOT / 'index.html').read_text())
    for link in page.links:
        if link.startswith('#'):
            if link[1:] not in page.ids:
                page.errors.append(f'Broken section link: {link}')
        elif not urlsplit(link).scheme:
            if not (ROOT / link.lstrip('/')).is_file():
                page.errors.append(f'Missing local asset: {link}')
    if page.headings != 1:
        page.errors.append('The page must have exactly one h1')
    if not (ROOT / 'assets/spandana-resume.pdf').read_bytes().startswith(b'%PDF-'):
        page.errors.append('The downloadable resume is not a PDF')
    for required in ('Dockerfile', 'nginx.conf', 'Jenkinsfile'):
        if not (ROOT / required).is_file():
            page.errors.append(f'Missing deployment file: {required}')
    if page.errors:
        print('\n'.join(page.errors), file=sys.stderr)
        return 1
    print(f'Content validated: {len(page.ids)} anchors, {len(page.links)} links/assets, and resume PDF.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
