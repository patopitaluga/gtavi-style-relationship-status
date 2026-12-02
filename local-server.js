const fs = require('fs');
const path = require('path');

require('http').createServer((req, res) => {
  console.log (req.url);

  if (req.url === '/pricedown.otf') {
    res.writeHead(200, { 'Content-Type': 'application/x-font-opentype' });
    res.end(fs.readFileSync(path.resolve(__dirname, './pricedown.otf')));
  }
  if (req.url === '/gta-art-deco-regular.ttf') {
    res.writeHead(200, { 'Content-Type': 'application/octet-stream' });
    res.end(fs.readFileSync(path.resolve(__dirname, './gta-art-deco-regular.ttf')));
  }
  if (req.url === '/gta-art-deco-medium.ttf') {
    res.writeHead(200, { 'Content-Type': 'application/octet-stream' });
    res.end(fs.readFileSync(path.resolve(__dirname, './gta-art-deco-medium.ttf')));
  }
  if (req.url === '/characters.png') {
    res.writeHead(200, { 'Content-Type': 'image/png' });
    res.end(fs.readFileSync(path.resolve(__dirname, './characters.png')));
  }
  const iconFiles = {
    '/icons/apple-touch-icon.png': 'image/png',
    '/icons/favicon.ico': 'image/x-icon',
    '/icons/favicon-32x32.png': 'image/png',
    '/icons/favicon-16x16.png': 'image/png',
    '/icons/site.webmanifest': 'application/manifest+json',
    '/icons/android-chrome-192x192.png': 'image/png',
    '/icons/android-chrome-512x512.png': 'image/png'
  };
  if (iconFiles[req.url]) {
    res.writeHead(200, { 'Content-Type': iconFiles[req.url] });
    res.end(fs.readFileSync(path.resolve(__dirname, `.${req.url}`)));
  }
  if (req.url === '/')
    res.end(fs.readFileSync(path.resolve(__dirname, './index.html'), 'utf8'));
}).listen(3000, () => console.log('Listening port 3000'));
