const express = require('express');
const app = express();

app.get('/health', (req, res) => res.json({ status: 'ok' }));
app.get('/api/hello', (req, res) =>
  res.json({ message: 'Hello depuis le pipeline CI/CD !',
    version: process.env.APP_VERSION || 'dev' }));

module.exports = app;
