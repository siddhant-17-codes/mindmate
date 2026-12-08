// Firebase ID token verification (no Firebase Admin SDK needed on Workers).
// Tokens are RS256 JWTs signed by Google's securetoken service account.
import { createRemoteJWKSet, jwtVerify, type JWTVerifyGetKey } from 'jose';

export const FIREBASE_JWKS_URL =
  'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';

export interface AuthUser {
  uid: string;
  emailVerified: boolean;
}

export type VerifyToken = (token: string) => Promise<AuthUser>;

export class AuthError extends Error {}

export function firebaseVerifier(
  projectId: string,
  keys: JWTVerifyGetKey = createRemoteJWKSet(new URL(FIREBASE_JWKS_URL)),
): VerifyToken {
  return async (token) => {
    try {
      const { payload } = await jwtVerify(token, keys, {
        issuer: `https://securetoken.google.com/${projectId}`,
        audience: projectId,
        algorithms: ['RS256'],
        clockTolerance: 30,
      });
      if (typeof payload.sub !== 'string' || payload.sub.length === 0) {
        throw new AuthError('token has no subject');
      }
      const authTime = payload.auth_time;
      if (typeof authTime === 'number' && authTime * 1000 > Date.now() + 30_000) {
        throw new AuthError('auth_time is in the future');
      }
      return { uid: payload.sub, emailVerified: payload.email_verified === true };
    } catch (e) {
      throw e instanceof AuthError ? e : new AuthError('invalid token');
    }
  };
}

export function bearer(header: string | undefined): string | null {
  const m = header?.match(/^Bearer\s+(.+)$/i);
  return m ? m[1].trim() : null;
}
