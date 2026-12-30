import { Injectable, PLATFORM_ID, inject, signal } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';
import type Keycloak from 'keycloak-js';
import { APP_NAME, publicUrls } from './config';

/** Login with Keycloak (authorization code + PKCE). Does nothing during server rendering. */
@Injectable({ providedIn: 'root' })
export class Auth {
  private readonly app = inject(APP_NAME);
  private keycloak?: Keycloak;

  readonly ready = signal(false);
  readonly user = signal<string | null>(null);
  readonly roles = signal<string[]>([]);
  readonly error = signal('');

  constructor() {
    if (isPlatformBrowser(inject(PLATFORM_ID))) void this.start();
  }

  private async start() {
    try {
      const { default: KeycloakClient } = await import('keycloak-js');
      this.keycloak = new KeycloakClient({
        url: publicUrls().auth,
        realm: 'gozivora',
        clientId: `gozivora-${this.app}`,
      });
      const loggedIn = await this.keycloak.init({
        onLoad: 'check-sso',
        silentCheckSsoRedirectUri: `${location.origin}/silent-check-sso.html`,
        pkceMethod: 'S256',
        checkLoginIframe: false,
      });
      if (loggedIn) {
        this.user.set(this.keycloak.tokenParsed?.['preferred_username'] ?? null);
        this.roles.set(this.keycloak.realmAccess?.roles ?? []);
      }
    } catch {
      this.error.set('The sign-in service is not reachable. Try again in a minute.');
    }
    this.ready.set(true);
  }

  login = () => this.keycloak?.login();
  logout = () => this.keycloak?.logout({ redirectUri: `${location.origin}/` });

  async token(): Promise<string> {
    if (!this.keycloak) return '';
    await this.keycloak.updateToken(30).catch(() => this.login());
    return this.keycloak.token ?? '';
  }
}
