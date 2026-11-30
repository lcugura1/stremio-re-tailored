#!/usr/bin/env node

// Copyright (C) 2017-2026 Smart code 203358507

// Serves the production build to the Stremio desktop shell on 127.0.0.1 only.
// Usage: node desktop/serve.js [port]

const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = Number(process.argv[2]) || 11480;
const BUILD_PATH = path.resolve(__dirname, '..', 'build');
const HASHED_ASSETS = /^[0-9a-f]{40}$/;

const CONTENT_TYPES = {
    '.html': 'text/html; charset=utf-8',
    '.js': 'text/javascript; charset=utf-8',
    '.css': 'text/css; charset=utf-8',
    '.json': 'application/json; charset=utf-8',
    '.wasm': 'application/wasm',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.svg': 'image/svg+xml',
    '.ico': 'image/x-icon',
    '.webp': 'image/webp',
    '.ttf': 'font/ttf',
    '.woff': 'font/woff',
    '.woff2': 'font/woff2',
    '.map': 'application/json; charset=utf-8',
    '.txt': 'text/plain; charset=utf-8',
};

const server = http.createServer((req, res) => {
    const { pathname } = new URL(req.url, 'http://localhost');
    const relative = decodeURIComponent(pathname).replace(/^\/+/, '') || 'index.html';
    const filePath = path.resolve(BUILD_PATH, relative);

    // Never serve anything outside the build directory
    if (filePath !== BUILD_PATH && !filePath.startsWith(BUILD_PATH + path.sep)) {
        res.writeHead(403).end();
        return;
    }

    fs.stat(filePath, (error, stats) => {
        const target = !error && stats.isDirectory() ? path.join(filePath, 'index.html') : filePath;
        fs.readFile(target, (readError, data) => {
            if (readError) {
                res.writeHead(404, { 'cache-control': 'no-store' }).end('Not found');
                return;
            }

            const [root] = path.relative(BUILD_PATH, target).split(path.sep);
            res.writeHead(200, {
                'content-type': CONTENT_TYPES[path.extname(target).toLowerCase()] ?? 'application/octet-stream',
                'cache-control': HASHED_ASSETS.test(root) ? 'public, max-age=31536000, immutable' : 'no-cache',
            });
            res.end(data);
        });
    });
});

server.listen(PORT, '127.0.0.1', () => process.stdout.write(`Serving ${BUILD_PATH} on http://127.0.0.1:${PORT}/\n`));
