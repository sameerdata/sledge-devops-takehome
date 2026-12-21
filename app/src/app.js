const express = require('express');
const { S3Client, GetObjectCommand } = require('@aws-sdk/client-s3');   // NEW
const { getSignedUrl } = require('@aws-sdk/s3-request-presigner');     // NEW

const app = express();
const s3 = new S3Client({});                                           // NEW

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok' });
});

// NEW: returns a short-lived download link for one file
app.get('/files/:key', async (req, res) => {
  const command = new GetObjectCommand({
    Bucket: process.env.BUCKET_NAME,
    Key: req.params.key,
  });
  const url = await getSignedUrl(s3, command, { expiresIn: 300 });
  res.json({ url });
});

module.exports = app;