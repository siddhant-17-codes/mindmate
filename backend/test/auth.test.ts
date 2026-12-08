import { beforeAll, describe, expect, test } from 'vitest';
import { SignJWT, createLocalJWKSet, exportJWK, generateKeyPair, type JWK } from 'jose';
import { AuthError, bearer, firebaseVerifier } from '../src/auth';

const PROJECT = 'demo-mindmate';
let privateKey: CryptoKey;
let jwks: { keys: JWK[] };

beforeAll(async () => {
  const pair = await generateKeyPair('RS256');
  privateKey = pair.privateKey;
  jwks = { keys: [{ ...(await exportJWK(pair.publicKey)), kid: 'k1', alg: 'RS256' }] };
});

function token(over: { iss?: string; aud?: string; sub?: string; exp?: number } = {}) {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({ email_verified: true, auth_time: now - 60 })
    .setProtectedHeader({ alg: 'RS256', kid: 'k1' })
    .setIssuer(over.iss ?? `https://securetoken.google.com/${PROJECT}`)
    .setAudience(over.aud ?? PROJECT)
    .setSubject(over.sub ?? 'alice')
    .setIssuedAt(now - 60)
    .setExpirationTime(over.exp ?? now + 3600)
    .sign(privateKey);
}

const verify = () => firebaseVerifier(PROJECT, createLocalJWKSet(jwks));

describe('Firebase ID token verification', () => {
  test('accepts a valid token', async () => {
    expect(await verify()(await token())).toEqual({ uid: 'alice', emailVerified: true });
  });
  test('rejects another project', async () => {
    await expect(verify()(await token({ aud: 'someone-else' }))).rejects.toBeInstanceOf(AuthError);
  });
  test('rejects a wrong issuer', async () => {
    await expect(verify()(await token({ iss: 'https://evil.example' }))).rejects.toBeInstanceOf(AuthError);
  });
  test('rejects an expired token', async () => {
    await expect(verify()(await token({ exp: Math.floor(Date.now() / 1000) - 3600 }))).rejects.toBeInstanceOf(AuthError);
  });
  test('rejects garbage', async () => {
    await expect(verify()('not.a.jwt')).rejects.toBeInstanceOf(AuthError);
  });
  test('rejects a token signed by another key', async () => {
    const other = await generateKeyPair('RS256');
    const forged = await new SignJWT({})
      .setProtectedHeader({ alg: 'RS256', kid: 'k1' })
      .setIssuer(`https://securetoken.google.com/${PROJECT}`)
      .setAudience(PROJECT).setSubject('mallory').setExpirationTime('1h')
      .sign(other.privateKey);
    await expect(verify()(forged)).rejects.toBeInstanceOf(AuthError);
  });
});

describe('bearer header', () => {
  test('extracts the token', () => expect(bearer('Bearer abc.def')).toBe('abc.def'));
  test('returns null otherwise', () => {
    expect(bearer(undefined)).toBeNull();
    expect(bearer('Basic xyz')).toBeNull();
  });
});
