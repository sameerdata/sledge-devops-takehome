const { SecretsManagerClient, GetSecretValueCommand } = require('@aws-sdk/client-secrets-manager');

const client = new SecretsManagerClient({});
let cached;

// Reads the app's secret from Secrets Manager once and keeps it in memory.
async function loadSecrets() {
  if (cached) return cached;
  const result = await client.send(
    new GetSecretValueCommand({ SecretId: process.env.SECRET_ID })
  );
  cached = JSON.parse(result.SecretString);
  return cached;
}

module.exports = { loadSecrets };