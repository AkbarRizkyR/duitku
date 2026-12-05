(function () {
  function base64UrlToUint8Array(base64Url) {
    const padding = '='.repeat((4 - (base64Url.length % 4)) % 4);
    const base64 = (base64Url + padding).replace(/-/g, '+').replace(/_/g, '/');
    const raw = atob(base64);
    const bytes = new Uint8Array(raw.length);
    for (let i = 0; i < raw.length; i++) {
      bytes[i] = raw.charCodeAt(i);
    }
    return bytes;
  }

  function randomChallenge() {
    const bytes = new Uint8Array(32);
    crypto.getRandomValues(bytes);
    return bytes;
  }

  window.duitkuWebAuthn = {
    async isSupported() {
      if (
        typeof window.PublicKeyCredential === 'undefined' ||
        typeof window.PublicKeyCredential
          .isUserVerifyingPlatformAuthenticatorAvailable !== 'function'
      ) {
        return false;
      }
      try {
        return await window.PublicKeyCredential
          .isUserVerifyingPlatformAuthenticatorAvailable();
      } catch (_) {
        return false;
      }
    },

    isAppleMobile() {
      return /iPhone|iPad|iPod/i.test(navigator.userAgent || '');
    },

    async register(userId, userEmail) {
      const encoder = new TextEncoder();
      const credential = await navigator.credentials.create({
        publicKey: {
          challenge: randomChallenge(),
          rp: {
            name: 'Duitku',
            id: window.location.hostname,
          },
          user: {
            id: encoder.encode(userId || 'duitku-user'),
            name: userEmail || 'pengguna@duitku.app',
            displayName: userEmail || 'Pengguna Duitku',
          },
          pubKeyCredParams: [
            { type: 'public-key', alg: -7 },
            { type: 'public-key', alg: -257 },
          ],
          authenticatorSelection: {
            authenticatorAttachment: 'platform',
            residentKey: 'preferred',
            userVerification: 'required',
          },
          timeout: 60000,
        },
      });
      if (!credential || !credential.id) {
        throw new Error('NO_CREDENTIAL');
      }
      return credential.id;
    },

    async authenticate(credentialId) {
      const assertion = await navigator.credentials.get({
        publicKey: {
          challenge: randomChallenge(),
          rpId: window.location.hostname,
          allowCredentials: [
            {
              id: base64UrlToUint8Array(credentialId),
              type: 'public-key',
              transports: ['internal'],
            },
          ],
          userVerification: 'required',
          timeout: 60000,
        },
      });
      return Boolean(assertion && assertion.id);
    },
  };
})();
