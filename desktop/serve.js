#!/usr/bin/env node

// Copyright (C) 2017-2026 Smart code 203358507

// Serves the production build to the Stremio desktop shell on 127.0.0.1 and
// forwards /server/* to the local streaming server. The interface then reaches
// the streaming server on its own origin, so the server's CORS policy stays as
// it is: no other website gains access it did not already have.
// Usage: node desktop/serve.js [port]

const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = Number(process.argv[2]) || 11480;
const BUILD_PATH = path.resolve(__dirname, '..', 'build');
const HASHED_ASSETS = /^[0-9a-f]{40}$/;
const STREAMING_SERVER = { host: '127.0.0.1', port: 11470 };
const STREAMING_SERVER_PREFIX = '/server/';
// Only answer requests addressed to this machine by name, which defeats DNS rebinding
const ALLOWED_HOSTS = new Set([`127.0.0.1:${PORT}`, `localhost:${PORT}`]);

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

const proxyToStreamingServer = (req, res) => {
    const upstream = http.request({
        ...STREAMING_SERVER,
        method: req.method,
        path: req.url.slice(STREAMING_SERVER_PREFIX.length - 1),
        headers: { ...req.headers, host: `${STREAMING_SERVER.host}:${STREAMING_SERVER.port}` },
    }, (upstreamRes) => {
        res.writeHead(upstreamRes.statusCode ?? 502, upstreamRes.headers);
        upstreamRes.pipe(res);
    });

    upstream.on('error', () => {
        if (!res.headersSent) {
            res.writeHead(502, { 'cache-control': 'no-store' });
        }
        res.end();
    });

    // Stop the upstream transfer when the player abandons a request (seeking, closing)
    res.on('close', () => upstream.destroy());
    req.pipe(upstream);
};

const serveStatic = (req, res) => {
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
};

const server = http.createServer((req, res) => {
    if (!ALLOWED_HOSTS.has(req.headers.host ?? '')) {
        res.writeHead(421, { 'cache-control': 'no-store' }).end();
        return;
    }

    if (req.url.startsWith(STREAMING_SERVER_PREFIX)) {
        proxyToStreamingServer(req, res);
    } else {
        serveStatic(req, res);
    }
});

server.listen(PORT, '127.0.0.1', () => process.stdout.write(`Serving ${BUILD_PATH} on http://127.0.0.1:${PORT}/\n`));
