const serverless = require('serverless-http');
const app = require('./app');
const { loadSecrets } = require('./secrets');

const handler = serverless(app);

// Load secrets on cold start, before the first request is handled.
const ready = loadSecrets().then((secrets) => {
  app.locals.secrets = secrets;
});

module.exports.handler = async (event, context) => {
  await ready;
  return handler(event, context);
};